from __future__ import annotations

import argparse
import html
import json
import math
import re
from dataclasses import dataclass
from functools import cached_property
from heapq import heappop, heappush
from pathlib import Path
from xml.etree import ElementTree as ET


ROW_HEIGHT = 27.25
HEADER_HEIGHT = 29.75
GUTTER_WIDTH = 42.0
# Keep table footprints stable so larger glyphs do not shift the saved layout.
LAYOUT_PADDING = 9.0
LAYOUT_FONT_SIZE = 10.5
CELL_PADDING = 5.0
BODY_FONT_SIZE = 18.0
HEADER_FONT_SIZE = 19.0
WRAPPED_FONT_SIZE = 8.8
WRAPPED_LINE_HEIGHT = 13.2
BASELINE_OFFSET = 0.31
LABEL_FONT_SIZE = 17.0
INK = "#222222"
HEADER_FILL = "#C0C0C0"
ROUTE_MARGIN = 12.0
PORT_LENGTH = 18.0
SCALE = 1.15
CANVAS_PADDING = 8.0


@dataclass
class Column:
    name: str
    type: str
    logical_name: str
    logical_type: str
    primary_key: bool
    nullable: bool
    unique: bool
    index: int


@dataclass
class Table:
    name: str
    subject_area_id: str
    table_id: str
    logical_name: str
    columns: list[Column]
    x: float
    y: float

    @cached_property
    def type_width(self) -> float:
        types = (value for column in self.columns for value in (column.type, column.logical_type))
        return max(156.0, min(200.0, math.ceil(
            max(text_width(value, LAYOUT_FONT_SIZE) for value in types) + 2 * LAYOUT_PADDING
        )))

    @cached_property
    def width(self) -> float:
        names = (value for column in self.columns for value in (column.name, column.logical_name))
        name_width = max(text_width(value, LAYOUT_FONT_SIZE) for value in names)
        header_width = max(text_width(value, 12) for value in (self.name, self.logical_name))
        return min(520.0, math.ceil(max(
            GUTTER_WIDTH + self.type_width + name_width + 2 * LAYOUT_PADDING,
            header_width + 2 * LAYOUT_PADDING,
        )))

    @cached_property
    def height(self) -> float:
        return HEADER_HEIGHT + len(self.columns) * ROW_HEIGHT

    def column_y(self, column_name: str) -> float:
        column = next(c for c in self.columns if c.name == column_name)
        return self.y + HEADER_HEIGHT + (column.index + 0.5) * ROW_HEIGHT


@dataclass
class Relation:
    source_table: str
    source_column: str
    target_table: str
    target_column: str
    source_cardinality: str
    target_cardinality: str
    points: list[tuple[float, float]]
    source_label: tuple[float, float]
    target_label: tuple[float, float]


def parse_properties(text: str) -> dict[str, str]:
    result: dict[str, str] = {}
    pattern = re.compile(
        r"(?m)^\s*(?P<key>[A-Za-z_][A-Za-z0-9_]*)\s*:\s*"
        r"(?P<value>'(?:\\.|[^'])*'|[^,\r\n]+)\s*,?\s*$"
    )
    for match in pattern.finditer(text):
        value = match.group("value").strip()
        if value.startswith("'") and value.endswith("'"):
            value = value[1:-1].replace("\\'", "'").replace("\\\\", "\\")
        result[match.group("key")] = value
    return result


def parse_dbml(path: Path) -> tuple[list[Table], list[tuple[str, str, str, str]]]:
    text = path.read_text(encoding="utf-8-sig")
    tables: list[Table] = []
    refs: list[tuple[str, str, str, str]] = []
    inline_ref_setting = re.compile(
        r"'(?:\\.|[^'])*'|`[^`]*`|(?:^|,)\s*ref\s*:\s*(?P<reference>[^,]*)",
        re.I,
    )
    identifier = r'"[^"]+"|`[^`]+`|[A-Za-z_][A-Za-z0-9_]*'
    inline_ref_target = re.compile(
        rf"\s*(?P<direction>[<>-])\s*(?P<table>{identifier})\.(?P<column>{identifier})\s*"
    )
    table_re = re.compile(
        r"(?ms)^\s*Table\s+(?P<name>[^\s\[{]+)\s*"
        r"(?:\[(?P<properties>.*?)\]\s*)?"
        r"\{(?P<body>.*?)^\s*\}"
    )
    for match in table_re.finditer(text):
        table_name = match.group("name").strip('"`')
        props = parse_properties(match.group("properties") or "")
        columns: list[Column] = []
        body_lines = (match.group("body") or "").splitlines()
        line_index = 0
        while line_index < len(body_lines):
            column_match = re.match(
                r'^\s*(?P<name>"[^"]+"|`[^`]+`|[A-Za-z_][A-Za-z0-9_]*)'
                r'\s+(?P<type>"[^"]+"|[A-Za-z_][A-Za-z0-9_]*(?:\([^)]*\))?)'
                r"(?P<tail>.*)$",
                body_lines[line_index],
            )
            if not column_match:
                line_index += 1
                continue
            tail = column_match.group("tail")
            settings = ""
            bracket = tail.find("[")
            if bracket >= 0:
                builder = [tail[bracket + 1 :]]
                while "]" not in "\n".join(builder):
                    line_index += 1
                    if line_index >= len(body_lines):
                        raise ValueError(
                            f"Incomplete attribute block for "
                            f"{column_match.group('name')} in {match.group('name')}"
                        )
                    builder.append(body_lines[line_index])
                settings = re.sub(r"\].*$", "", "\n".join(builder), flags=re.S)
            column_name = column_match.group("name").strip('"`')
            for setting_match in inline_ref_setting.finditer(settings):
                reference = setting_match.group("reference")
                if reference is None:
                    continue
                target_match = inline_ref_target.fullmatch(reference)
                if target_match is None:
                    raise ValueError(f"Invalid inline reference on '{table_name}.{column_name}': ref: {reference}")
                a = (table_name, column_name)
                b = (target_match.group("table").strip('"`'), target_match.group("column").strip('"`'))
                if target_match.group("direction") == "<":
                    a, b = b, a
                refs.append((*a, *b))
            metadata = parse_properties(settings)
            settings_without_meta = settings
            primary_key = bool(
                re.search(r"(?:^|,)\s*(?:pk|primary\s+key)\s*(?:,|$)", settings_without_meta, re.I)
            )
            unique = bool(re.search(r"(?:^|,)\s*unique\s*(?:,|$)", settings_without_meta, re.I))
            nullable = not bool(
                re.search(r"(?:^|,)\s*not\s+null\s*(?:,|$)", settings_without_meta, re.I)
            )
            columns.append(
                Column(
                    name=column_name,
                    type=column_match.group("type").strip('"'),
                    logical_name=metadata.get("logical_name", metadata.get("logicalName", column_match.group("name").strip('"`'))),
                    logical_type=metadata.get("logical_type", metadata.get("logicalType", "")),
                    primary_key=primary_key,
                    nullable=nullable,
                    unique=unique,
                    index=len(columns),
                )
            )
            line_index += 1
        if not columns:
            raise ValueError(f"No columns parsed for table {match.group('name')}")
        tables.append(
            Table(
                name=table_name,
                subject_area_id=props.get("subject_area_id", props.get("subjectAreaId", "")),
                table_id=props.get("table_id", props.get("tableId", "")),
                logical_name=props.get("logical_name", props.get("logicalName", match.group("name"))),
                columns=columns,
                x=0,
                y=0,
            )
        )
    ref_re = re.compile(
        r"(?m)^\s*Ref:\s*(?P<a_table>[^.\s]+)\.(?P<a_column>[^\s<>]+)\s*"
        r"(?P<direction>[<>-]+)\s*(?P<b_table>[^.\s]+)\.(?P<b_column>[^\s]+)"
    )
    for match in ref_re.finditer(text):
        a = (match.group("a_table").strip('"`'), match.group("a_column").strip('"`'))
        b = (match.group("b_table").strip('"`'), match.group("b_column").strip('"`'))
        if match.group("direction") == "<":
            a, b = b, a
        refs.append((a[0], a[1], b[0], b[1]))
    return tables, refs


def read_subject_areas(path: Path) -> dict[str, str]:
    result: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        cells = [cell.strip() for cell in line.split("|")]
        if len(cells) >= 5 and re.fullmatch(r"SA_\d{2}", cells[2]):
            result[cells[2]] = cells[3]
    return result


def add_positions(tables: list[Table], layout_path: Path) -> None:
    layout = json.loads(layout_path.read_text(encoding="utf-8-sig"))
    positions = {
        item["name"]: (float(item["x"]) * SCALE, float(item["y"]) * SCALE)
        for item in layout["defaultView"]["tablePositions"]
    }
    table_names = {table.name for table in tables}
    if table_names != set(positions):
        missing = sorted(table_names - set(positions))
        extra = sorted(set(positions) - table_names)
        raise ValueError(f"DBML/layout mismatch; missing={missing}, extra={extra}")
    for table in tables:
        table.x, table.y = positions[table.name]


def relation_cardinality(
    source: Table, source_column: str, target: Table, target_column: str
) -> tuple[str, str]:
    source_field = next(c for c in source.columns if c.name == source_column)
    target_field = next(c for c in target.columns if c.name == target_column)
    source_cardinality = "1" if (source_field.unique or source_field.primary_key) else "0..N"
    target_cardinality = "1" if target_field.primary_key or target_field.unique else "0..1"
    if source_field.nullable:
        source_cardinality = "0..N" if source_cardinality == "0..N" else "0..1"
    return source_cardinality, target_cardinality


def segment_intersection(
    a: tuple[float, float],
    b: tuple[float, float],
    c: tuple[float, float],
    d: tuple[float, float],
) -> tuple[float, float] | None:
    if a[0] == b[0] and c[1] == d[1]:
        x, y = a[0], c[1]
        if min(a[1], b[1]) < y < max(a[1], b[1]) and min(c[0], d[0]) < x < max(c[0], d[0]):
            return x, y
    if a[1] == b[1] and c[0] == d[0]:
        x, y = c[0], a[1]
        if min(a[0], b[0]) < x < max(a[0], b[0]) and min(c[1], d[1]) < y < max(c[1], d[1]):
            return x, y
    return None


def simplify(points: list[tuple[float, float]]) -> list[tuple[float, float]]:
    result = [points[0]]
    for point in points[1:]:
        if point != result[-1]:
            result.append(point)
    changed = True
    while changed:
        changed = False
        compact = [result[0]]
        for point in result[1:]:
            compact.append(point)
            if len(compact) >= 3:
                a, b, c = compact[-3:]
                if (a[0] == b[0] == c[0]) or (a[1] == b[1] == c[1]):
                    compact.pop(-2)
        if len(compact) != len(result):
            result = compact
            changed = True
    return result


def segment_touches_obstacle(
    start: tuple[float, float],
    end: tuple[float, float],
    table: Table,
    margin: float,
) -> bool:
    left = table.x - margin
    right = table.x + table.width + margin
    top = table.y - margin
    bottom = table.y + table.height + margin
    return segment_hits_box(start, end, (left, top, right, bottom))


def segment_hits_box(start, end, box) -> bool:
    left, top, right, bottom = box
    if start[0] == end[0]:
        x = start[0]
        return left < x < right and max(min(start[1], end[1]), top) < min(
            max(start[1], end[1]), bottom
        )
    y = start[1]
    return top < y < bottom and max(min(start[0], end[0]), left) < min(
        max(start[0], end[0]), right
    )


def shortest_orthogonal_path(
    start: tuple[float, float],
    end: tuple[float, float],
    tables: list[Table],
    occupied: list[tuple[tuple[float, float], tuple[float, float]]],
) -> tuple[float, list[tuple[float, float]]]:
    xs = {start[0], end[0]}
    ys = {start[1], end[1]}
    for table in tables:
        xs.update((table.x - ROUTE_MARGIN, table.x + table.width + ROUTE_MARGIN))
        ys.update((table.y - ROUTE_MARGIN, table.y + table.height + ROUTE_MARGIN))
    for a, b in occupied:
        if a[0] == b[0]:
            xs.update((a[0] - 7, a[0] + 7))
        else:
            ys.update((a[1] - 7, a[1] + 7))
    points = [(x, y) for x in sorted(xs) for y in sorted(ys)]
    neighbors = {point: [] for point in points}
    rows: dict[float, list[tuple[float, float]]] = {}
    columns: dict[float, list[tuple[float, float]]] = {}
    for point in points:
        rows.setdefault(point[1], []).append(point)
        columns.setdefault(point[0], []).append(point)
    for axis, point_groups in enumerate((rows.values(), columns.values())):
        for group in point_groups:
            for point, other in zip(group, group[1:]):
                if any(
                    segment_touches_obstacle(point, other, table, ROUTE_MARGIN)
                    for table in tables
                ):
                    continue
                distance = other[axis] - point[axis]
                cost = distance + line_penalty(point, other, occupied)
                neighbors[point].append((other, axis, cost))
                neighbors[other].append((point, axis, cost))
    start_state = (start, 0)
    queue = [(0.0, start_state)]
    distances = {start_state: 0.0}
    previous = {}
    while queue:
        distance, state = heappop(queue)
        if distance != distances.get(state):
            continue
        point, axis = state
        if point == end:
            path = [point]
            while state != start_state:
                state = previous[state]
                path.append(state[0])
            return distance, path[::-1]
        for neighbor, edge_axis, cost in neighbors[point]:
            next_state = (neighbor, edge_axis)
            candidate = distance + cost + (20 if axis != edge_axis else 0)
            if candidate >= distances.get(next_state, math.inf):
                continue
            distances[next_state] = candidate
            previous[next_state] = state
            heappush(queue, (candidate, next_state))
    raise ValueError(f"Could not route relation orthogonally from {start} to {end}")


def line_penalty(start, end, occupied) -> float:
    axis = 1 if start[0] == end[0] else 0
    across = 1 - axis
    low, high = sorted((start[axis], end[axis]))
    cost = 0.0
    for a, b in occupied:
        if a[across] == b[across]:
            separation = abs(start[across] - a[across])
            overlap = min(high, max(a[axis], b[axis])) - max(low, min(a[axis], b[axis]))
            if separation < 6 and overlap > 0:
                cost += overlap * (100 if separation < 1 else 8)
        elif low < a[axis] <= high and (
            min(a[across], b[across]) <= start[across] <= max(a[across], b[across])
        ):
            cost += 75
    return cost


def route_relations(
    tables: list[Table],
    refs: list[tuple[str, str, str, str]],
) -> list[Relation]:
    by_name = {table.name: table for table in tables}
    relations: list[Relation] = []
    endpoints: dict[tuple[str, str], list[int]] = {}
    for index, (st, sc, tt, tc) in enumerate(refs):
        for endpoint in {(st, sc), (tt, tc)}:
            endpoints.setdefault(endpoint, []).append(index)
    occupied = []
    for index, (source_table_name, source_column, target_table_name, target_column) in enumerate(refs):
        source = by_name[source_table_name]
        target = by_name[target_table_name]
        source_ports = endpoints[source_table_name, source_column]
        target_ports = endpoints[target_table_name, target_column]
        sy = source.column_y(source_column) + (source_ports.index(index) - (len(source_ports) - 1) / 2) * 7
        ty = target.column_y(target_column) + (target_ports.index(index) - (len(target_ports) - 1) / 2) * 7
        best_points = None
        best_cost = math.inf
        for sx_candidate in (source.x, source.x + source.width):
            for tx_candidate in (target.x, target.x + target.width):
                start = (sx_candidate, sy)
                end = (tx_candidate, ty)
                start_outside = (
                    sx_candidate + (-PORT_LENGTH if sx_candidate == source.x else PORT_LENGTH),
                    sy,
                )
                end_outside = (
                    tx_candidate + (-PORT_LENGTH if tx_candidate == target.x else PORT_LENGTH),
                    ty,
                )
                if any(
                    (table is not source and segment_touches_obstacle(start, start_outside, table, ROUTE_MARGIN))
                    or (table is not target and segment_touches_obstacle(end, end_outside, table, ROUTE_MARGIN))
                    for table in tables
                ):
                    continue
                try:
                    cost, path = shortest_orthogonal_path(
                        start_outside,
                        end_outside,
                        tables,
                        occupied,
                    )
                except ValueError:
                    continue
                cost += line_penalty(start, start_outside, occupied)
                cost += line_penalty(end, end_outside, occupied)
                if cost < best_cost:
                    best_cost = cost
                    best_points = simplify([start, *path, end])
        if best_points is None:
            raise ValueError(
                f"Could not route relation "
                f"{source_table_name}.{source_column} -> "
                f"{target_table_name}.{target_column}"
            )
        occupied.extend(zip(best_points, best_points[1:]))
        source_cardinality, target_cardinality = relation_cardinality(
            source, source_column, target, target_column
        )
        relations.append(
            Relation(
                source_table_name,
                source_column,
                target_table_name,
                target_column,
                source_cardinality,
                target_cardinality,
                best_points,
                (0.0, 0.0),
                (0.0, 0.0),
            )
        )
    place_cardinality_labels(tables, relations, occupied)
    return relations


def escape(value: str) -> str:
    return html.escape(str(value), quote=True)


def text_element(x: float, y: float, value: str, attributes: str) -> str:
    return (
        f'<text x="{x:.3f}" y="{y:.3f}" {attributes}>'
        f"{escape(value)}</text>"
    )


def text_width(value: str, font_size: float) -> float:
    return font_size * sum(
        0.70 if ord(character) < 128 else 1.0 for character in value
    )


def print_text_width(value: str) -> float:
    return sum(
        1.0 if ord(char) >= 128 or char in "MWmw@%" else
        0.40 if char in "ijlIft .,:;!|'" else
        0.72 if char.isupper() else 0.65
        for char in value
    )


def fitted_text_size(value: str, max_width: float, max_size: float) -> float:
    width = print_text_width(value)
    return min(max_size, max_width / width) if width else max_size


def render_cell_text(x: float, y: float, value: str, font: str, width: float) -> str:
    size = fitted_text_size(value, width, BODY_FONT_SIZE)
    if size < WRAPPED_FONT_SIZE and "_" in value:
        split = min(
            (match.end() for match in re.finditer(r"_(?=.)", value)),
            key=lambda index: max(print_text_width(value[:index]), print_text_width(value[index:])),
            default=len(value),
        )
        first, second = value[:split], value[split:]
        wrapped_size = min(fitted_text_size(line, width, WRAPPED_FONT_SIZE) for line in (first, second))
        if second and wrapped_size > size:
            baseline = y + wrapped_size * BASELINE_OFFSET
            return (
                f'<text {font} font-size="{wrapped_size:.2f}">'
                f'<tspan x="{x:.3f}" y="{baseline - WRAPPED_LINE_HEIGHT / 2:.3f}">{escape(first)}</tspan>'
                f'<tspan x="{x:.3f}" y="{baseline + WRAPPED_LINE_HEIGHT / 2:.3f}">{escape(second)}</tspan></text>'
            )
    return text_element(x, y + size * BASELINE_OFFSET, value, f'{font} font-size="{size:.2f}"')


def cardinality_half_size(label: str) -> tuple[float, float]:
    return text_width(label, LABEL_FONT_SIZE) / 2 + 4, LABEL_FONT_SIZE / 2 + 4


def render_table(
    table: Table, logical: bool, foreign_keys: set[tuple[str, str]]
) -> str:
    name = table.logical_name if logical else table.name
    header_size = fitted_text_size(name, table.width - 2 * CELL_PADDING, HEADER_FONT_SIZE)
    name_x = table.x + GUTTER_WIDTH + CELL_PADDING
    type_width = 0.0
    if not logical:
        max_type_width = max(
            print_text_width(value)
            for column in table.columns
            for value in (column.type, column.logical_type)
        ) * BODY_FONT_SIZE
        type_width = min(table.type_width, math.ceil(max_type_width + 2 * CELL_PADDING))
    separator_x = table.x + table.width - type_width
    font = f'font-family="Meiryo, sans-serif" fill="{INK}"'
    parts = [
        f'<g id="table_{escape(table.name)}" class="table" aria-label="{escape(name)}"'
        f' data-table="{escape(table.name)}" data-subject-area="{table.subject_area_id}">'
    ]
    parts.append(
        f'<rect x="{table.x:.3f}" y="{table.y:.3f}" width="{table.width:.3f}" '
        f'height="{table.height:.3f}" fill="#ffffff" stroke="{INK}" stroke-width="1"/>'
    )
    parts.append(
        f'<rect x="{table.x:.3f}" y="{table.y:.3f}" width="{table.width:.3f}" '
        f'height="{HEADER_HEIGHT:.3f}" fill="{HEADER_FILL}"/>'
    )
    parts.append(
        text_element(
            table.x + table.width / 2,
            table.y + HEADER_HEIGHT / 2 + header_size * BASELINE_OFFSET,
            name,
            f'{font} text-anchor="middle" font-weight="bold" font-size="{header_size:.2f}"',
        )
    )
    for column in table.columns:
        y = table.y + HEADER_HEIGHT + column.index * ROW_HEIGHT
        fill = "#ffffff" if column.index % 2 == 0 else "#f4f4f4"
        parts.append(
            f'<rect x="{table.x:.3f}" y="{y:.3f}" width="{table.width:.3f}" '
            f'height="{ROW_HEIGHT:.3f}" fill="{fill}"/>'
        )
        marker = (
            "PK"
            if column.primary_key
            else "FK"
            if (table.name, column.name) in foreign_keys
            else ""
        )
        center_y = y + ROW_HEIGHT / 2
        parts.append(
            text_element(
                table.x + GUTTER_WIDTH / 2,
                center_y + BODY_FONT_SIZE * BASELINE_OFFSET,
                marker,
                f'{font} text-anchor="middle" font-weight="bold" font-size="{BODY_FONT_SIZE}"',
            )
        )
        column_name = column.logical_name if logical else column.name
        parts.append(
            render_cell_text(name_x, center_y, column_name, font, separator_x - name_x - CELL_PADDING)
        )
        if not logical:
            parts.append(
                render_cell_text(
                    separator_x + CELL_PADDING, center_y, column.type, font, type_width - 2 * CELL_PADDING
                )
            )
        parts.append(
            f'<line x1="{table.x:.3f}" y1="{y + ROW_HEIGHT:.3f}" '
            f'x2="{table.x + table.width:.3f}" y2="{y + ROW_HEIGHT:.3f}" '
            'stroke="#d0d0d0" stroke-width="0.7"/>'
        )
        parts.append(f'<g data-column="{escape(column.name)}"/>')
    if not logical:
        parts.append(
            f'<line x1="{separator_x:.3f}" y1="{table.y + HEADER_HEIGHT:.3f}" '
            f'x2="{separator_x:.3f}" y2="{table.y + table.height:.3f}" '
            'stroke="#d0d0d0" stroke-width="0.7"/>'
        )
    parts.append("</g>")
    return "\n".join(parts)


def place_cardinality_labels(tables, relations, occupied) -> None:
    obstacles = [
        (table.x, table.y, table.x + table.width, table.y + table.height)
        for table in tables
    ]
    for relation in relations:
        for label, path, attribute in (
            (relation.source_cardinality, relation.points, "source_label"),
            (relation.target_cardinality, relation.points[::-1], "target_label"),
        ):
            half_width, half_height = cardinality_half_size(label)
            candidates = []
            traveled = 0.0
            for a, b in zip(path, path[1:]):
                length = math.dist(a, b)
                dx = (b[0] - a[0]) / length
                dy = (b[1] - a[1]) / length
                offsets = sorted({min(12.0, length / 2), length / 2, *range(12, math.ceil(length), 8)})
                for offset in offsets:
                    for side in (-1, 1):
                        x = a[0] + dx * offset + dy * side * (half_width + 6)
                        y = a[1] + dy * offset + dx * side * (half_height + 6)
                        candidates.append((traveled + offset, x, y))
                traveled += length
            for _, x, y in sorted(candidates):
                box = (x - half_width, y - half_height, x + half_width, y + half_height)
                left, top, right, bottom = box
                if any(left < r and l < right and top < b and t < bottom for l, t, r, b in obstacles):
                    continue
                if any(segment_hits_box(a, b, box) for a, b in occupied):
                    continue
                obstacles.append(box)
                setattr(relation, attribute, (x, y))
                break
            else:
                raise ValueError(f"No space for cardinality label at {path[0]}")


def render_bridge_paths(relations: list[Relation]) -> list[str]:
    bridges: list[str] = []
    for first_index, first in enumerate(relations):
        for second in relations[first_index + 1 :]:
            for first_segment in range(len(first.points) - 1):
                a, b = first.points[first_segment], first.points[first_segment + 1]
                for second_segment in range(len(second.points) - 1):
                    c, d = second.points[second_segment], second.points[second_segment + 1]
                    crossing = segment_intersection(a, b, c, d)
                    if not crossing:
                        continue
                    x, y = crossing
                    radius = 5.5
                    if a[0] == b[0]:
                        bridges.append(
                            f'<path class="bridge" data-over="relation_{first_index + 1}" '
                            f'd="M{x - radius:.3f},{y:.3f} Q{x:.3f},{y - radius:.3f} '
                            f'{x + radius:.3f},{y:.3f}"/>'
                        )
                    else:
                        bridges.append(
                            f'<path class="bridge" data-over="relation_{first_index + 1}" '
                            f'd="M{x:.3f},{y - radius:.3f} Q{x - radius:.3f},{y:.3f} '
                            f'{x:.3f},{y + radius:.3f}"/>'
                        )
    return bridges


def render_relations(relations: list[Relation]) -> str:
    parts = [
        f'<g id="relations" fill="none" stroke="{INK}" stroke-width="1.6" '
        'stroke-linecap="round" stroke-linejoin="round">'
    ]
    for index, relation in enumerate(relations, start=1):
        path = "M" + "L".join(f"{x:.3f},{y:.3f}" for x, y in relation.points)
        parts.append(
            f'<g id="relation_{index}" data-relation="{index}" class="relation">'
            f'<title>{escape(relation.source_table)}.{escape(relation.source_column)} → '
            f'{escape(relation.target_table)}.{escape(relation.target_column)}</title>'
            f'<path class="relation-line" d="{path}"/></g>'
        )
    bridges = render_bridge_paths(relations)
    if bridges:
        parts.append('<g id="line-bridges" class="crossing-bridges">')
        for bridge in bridges:
            underlay = bridge.replace('class="bridge"', 'class="bridge-underlay"').replace(
                '"/>', '" stroke="#ffffff" stroke-width="5"/>'
            )
            overlay = bridge.replace('"/>', f'" stroke="{INK}" stroke-width="1.6"/>')
            parts.extend([underlay, overlay])
        parts.append("</g>")
    parts.append("</g>")
    for relation in relations:
        for label, (x, y) in (
            (relation.source_cardinality, relation.source_label),
            (relation.target_cardinality, relation.target_label),
        ):
            parts.append(text_element(
                x, y, label,
                'class="cardinality" text-anchor="middle" dominant-baseline="central" '
                f'font-family="Meiryo, sans-serif" font-size="{LABEL_FONT_SIZE}" fill="{INK}"',
            ))
    return "\n".join(parts)


def render_svg(
    tables: list[Table],
    relations: list[Relation],
    logical: bool,
) -> str:
    bounds = [(table.x, table.y, table.x + table.width, table.y + table.height) for table in tables]
    for relation in relations:
        bounds.extend((x, y, x, y) for x, y in relation.points)
        for label, (x, y) in (
            (relation.source_cardinality, relation.source_label),
            (relation.target_cardinality, relation.target_label),
        ):
            half_width, half_height = cardinality_half_size(label)
            bounds.append((x - half_width, y - half_height, x + half_width, y + half_height))
    min_x = min(left for left, _, _, _ in bounds) - CANVAS_PADDING
    min_y = min(top for _, top, _, _ in bounds) - CANVAS_PADDING
    width = math.ceil(max(right for _, _, right, _ in bounds) - min_x + CANVAS_PADDING)
    height = math.ceil(max(bottom for _, _, _, bottom in bounds) - min_y + CANVAS_PADDING)
    parts = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width:.3f}" height="{height:.3f}" '
        f'viewBox="{min_x:.3f} {min_y:.3f} {width:.3f} {height:.3f}" role="img">',
        f'<rect x="{min_x:.3f}" y="{min_y:.3f}" width="{width:.3f}" height="{height:.3f}" fill="#ffffff"/>',
    ]
    parts.append(render_relations(relations))
    foreign_keys = {
        (relation.source_table, relation.source_column) for relation in relations
    }
    for table in tables:
        parts.append(render_table(table, logical, foreign_keys))
    parts.append("</svg>")
    return "\n".join(parts)


def validate_svg(path: Path, expected_tables: int, expected_columns: int, expected_relations: int) -> None:
    text = path.read_text(encoding="utf-8")
    ET.fromstring(text)
    table_count = len(re.findall(r'class="table"', text))
    column_count = len(re.findall(r'data-column="', text))
    relation_count = len(re.findall(r'class="relation"', text))
    if (table_count, column_count, relation_count) != (
        expected_tables,
        expected_columns,
        expected_relations,
    ):
        raise ValueError(
            f"SVG count mismatch for {path}: tables={table_count}, "
            f"columns={column_count}, relations={relation_count}"
        )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dbml", required=True)
    parser.add_argument("--layout", required=True)
    parser.add_argument("--subject-areas", required=True)
    parser.add_argument("--logical-output", required=True)
    parser.add_argument("--physical-output", required=True)
    args = parser.parse_args()

    tables, refs = parse_dbml(Path(args.dbml))
    add_positions(tables, Path(args.layout))
    subject_areas = read_subject_areas(Path(args.subject_areas))
    missing_areas = sorted({table.subject_area_id for table in tables} - subject_areas.keys())
    if missing_areas:
        raise ValueError(f"Undefined subject areas: {missing_areas}")
    relations = route_relations(tables, refs)
    column_count = sum(len(table.columns) for table in tables)
    outputs = (
        (Path(args.logical_output), True),
        (Path(args.physical_output), False),
    )
    for output, logical in outputs:
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(
            render_svg(tables, relations, logical),
            encoding="utf-8",
            newline="\n",
        )
        validate_svg(output, len(tables), column_count, len(relations))
    print(
        f"Rendered logical and physical SVGs: {len(tables)} tables, "
        f"{column_count} columns, {len(relations)} relations."
    )


if __name__ == "__main__":
    main()

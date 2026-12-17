-- adoc2md.lua
-- Pandoc Lua filter: AsciiDoc(AST) -> GFM 出力向けの整形
--   * アドモニション(NOTE/WARNING等) を "NOTE: 内容" 形式の段落へ変換
--   * サイドバー(****) の枠を除去し内容のみ残す
--   * テーブルキャプションをテーブル直前の太字行へ変換
--   * テーブルセル内の Para を Plain 化し、GFM パイプテーブルとして出力させる
--   * Pandoc の AsciiDoc リーダーがフッタ行として扱う行をボディ行へ戻す
--   * 空のアンカー Span を <a id="..."></a> へ変換
--   * H2「使用例」配下の「No／説明」テーブル(No列が（N）形式で連番)を、先頭に（N）を付けた箇条書きへ変換

local ADMONITIONS = {
  note = 'NOTE',
  tip = 'TIP',
  important = 'IMPORTANT',
  warning = 'WARNING',
  caution = 'CAUTION',
}

local function has_class(el, name)
  for _, c in ipairs(el.classes) do
    if c == name then return true end
  end
  return false
end

function Div(el)
  for cls, label in pairs(ADMONITIONS) do
    if has_class(el, cls) then
      local blocks = pandoc.List(el.content)
      -- Pandoc が付与するタイトル Div("Note" 等) を除去
      if #blocks > 0 and blocks[1].t == 'Div' and has_class(blocks[1], 'title') then
        blocks:remove(1)
      end
      local prefix = pandoc.List({ pandoc.Str(label .. ':') })
      local first = blocks[1]
      if first ~= nil and (first.t == 'Para' or first.t == 'Plain') then
        prefix:insert(pandoc.Space())
        prefix:extend(first.content)
        first.content = prefix
      else
        blocks:insert(1, pandoc.Para(prefix))
      end
      return blocks
    end
  end
  if has_class(el, 'sidebar') then
    return el.content
  end
  return nil
end

local function row_cells(row)
  return row.cells
end

-- パイプテーブルのセル内では改行を <br> で表現する
local function breaks_to_br(inlines)
  local out = pandoc.List()
  for _, il in ipairs(inlines) do
    if il.t == 'LineBreak' or il.t == 'SoftBreak' then
      out:insert(pandoc.RawInline('html', '<br>'))
    else
      out:insert(il)
    end
  end
  return out
end

local function flatten_cell(cell)
  local contents = cell.contents
  if #contents == 0 then return end
  for _, b in ipairs(contents) do
    if b.t ~= 'Para' and b.t ~= 'Plain' then return end
  end
  local inlines = pandoc.List()
  for i, b in ipairs(contents) do
    if i > 1 then inlines:insert(pandoc.LineBreak()) end
    inlines:extend(b.content)
  end
  cell.contents = { pandoc.Plain(breaks_to_br(inlines)) }
end

local function flatten_rows(rows)
  for _, row in ipairs(rows) do
    for _, cell in ipairs(row_cells(row)) do
      flatten_cell(cell)
    end
  end
end

function Table(tbl)
  -- フッタ行をボディ行へ戻す
  if #tbl.foot.rows > 0 then
    if #tbl.bodies == 0 then
      tbl.bodies:insert(pandoc.TableBody({}))
    end
    local body = tbl.bodies[#tbl.bodies].body
    for _, row in ipairs(tbl.foot.rows) do
      body:insert(row)
    end
    tbl.foot.rows = pandoc.List()
  end

  flatten_rows(tbl.head.rows)
  for _, b in ipairs(tbl.bodies) do
    flatten_rows(b.head)
    flatten_rows(b.body)
  end

  -- キャプションを太字行へ
  local long = tbl.caption.long
  if #long > 0 then
    local inlines = pandoc.List()
    for _, b in ipairs(long) do
      if b.content ~= nil then inlines:extend(b.content) end
    end
    tbl.caption = pandoc.Caption({}, nil)
    return { pandoc.Para({ pandoc.Strong(inlines) }), tbl }
  end
  return tbl
end

-- GFM ライターは (a) 言語名が未知("golang"等)だと言語指定を出力せず、(b) クラスの
-- 無いコードブロックはインデント形式で出力する。また、RawBlock で出力すると空行が
-- "&#10;" に置換されてしまう。そのため、言語名は先頭行のマーカーとしてコード内に
-- 埋め込み、ダミーのクラスを付けてフェンス形式で出力させ、後処理(adoc2md.ps1)で
-- フェンスの言語指定へ戻す。
--   @@adoc2md-lang:golang@@
function CodeBlock(el)
  local lang = el.classes[1] or ''
  el.text = '@@adoc2md-lang:' .. lang .. '@@\n' .. el.text
  el.classes = pandoc.List({ 'adoc2md' })
  return el
end

-- 相互参照リンクの class を落とし、通常の Markdown リンクとして出力させる
function Link(el)
  if #el.classes > 0 then
    el.classes = pandoc.List()
    return el
  end
  return nil
end

function Span(el)
  if el.identifier ~= '' and #el.content == 0 then
    return pandoc.RawInline('html', '<a id="' .. el.identifier .. '"></a>')
  end
  return nil
end

-- H2「使用例」配下の「No／説明」テーブルを箇条書き("- （N） 説明")へ変換する。
-- 変換するのは次の条件をすべて満たすテーブルのみ(満たさないものはテーブルのまま):
--   * 2列で、ヘッダー行の1列目が「No」
--   * ボディ行が1行以上あり、1列目がすべて（N）/(N)形式で、Nが1ずつ増える連番
-- 各項目は「1列目の番号表記(（N）/(N))＋半角スペース＋2列目のセル内容」とする。
local USAGE_HEADING = '使用例'

local function trim(s)
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- セルの文字列から「（N）」「(N)」の N を取り出す(該当しない場合は nil)
local function parse_number(cell)
  local s = pandoc.utils.stringify(cell.contents)
  s = s:gsub('（', '('):gsub('）', ')')
  local n = trim(s):match('^%((%d+)%)$')
  return n and tonumber(n) or nil
end

local function numbered_table_to_list(tbl)
  if #tbl.colspecs ~= 2 then return nil end
  if #tbl.head.rows ~= 1 or #tbl.bodies ~= 1 then return nil end
  local head_cells = tbl.head.rows[1].cells
  if trim(pandoc.utils.stringify(head_cells[1].contents)) ~= 'No' then return nil end

  local rows = tbl.bodies[1].body
  if #rows == 0 then return nil end
  local start, items = nil, pandoc.List()
  for i, row in ipairs(rows) do
    local cells = row.cells
    if #cells ~= 2 then return nil end
    local n = parse_number(cells[1])
    if n == nil then return nil end
    if i == 1 then
      start = n
    elseif n ~= start + i - 1 then
      return nil
    end
    local label = trim(pandoc.utils.stringify(cells[1].contents))
    local blocks = pandoc.List(cells[2].contents)
    local first = blocks[1]
    if first ~= nil and (first.t == 'Plain' or first.t == 'Para') then
      local inlines = pandoc.List({ pandoc.Str(label), pandoc.Space() })
      inlines:extend(first.content)
      blocks[1] = pandoc.Plain(inlines)
    else
      blocks:insert(1, pandoc.Plain({ pandoc.Str(label) }))
    end
    items:insert(blocks)
  end
  return pandoc.BulletList(items)
end

-- 「使用例」見出しの範囲を判定するため、文書内の最上位の見出しレベル(=H2)を基準にする
-- (--shift-heading-level-by の適用順に依存しないよう、絶対値ではなく相対で比較する)
function Pandoc(doc)
  local top_level = nil
  for _, b in ipairs(doc.blocks) do
    if b.t == 'Header' and (top_level == nil or b.level < top_level) then
      top_level = b.level
    end
  end
  if top_level == nil then return nil end

  local in_usage = false
  local out = pandoc.List()
  for _, b in ipairs(doc.blocks) do
    if b.t == 'Header' and b.level == top_level then
      in_usage = (trim(pandoc.utils.stringify(b.content)) == USAGE_HEADING)
    elseif in_usage and b.t == 'Table' then
      b = numbered_table_to_list(b) or b
    end
    out:insert(b)
  end
  doc.blocks = out
  return doc
end

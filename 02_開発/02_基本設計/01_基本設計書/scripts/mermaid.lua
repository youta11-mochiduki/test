local system = require 'pandoc.system'

local env = system.environment()
local puppetter_config = env.MERMAID_PUPPETTER_CONFIG

function RawInline(inline)
    if inline.format == "html" and inline.text:lower():match("^%s*<br%s*/?>%s*$") then
        return pandoc.LineBreak()
    end
end

local function has_class(block, class_name)
    for _, class in ipairs(block.classes) do
        if class == class_name then
            return true
        end
    end
    return false
end

local function read_binary(path)
    local file, err = io.open(path, "rb")

    if not file then
        error("生成されたMermaid画像を開けません: "
            .. path .. "\n"
            .. tostring(err))
    end

    local data = file:read("*all")
    file:close()

    return data
end

local function render_mermaid(source)
    local hash = pandoc.sha1(source)
    local image_name = "mermaid-" .. hash .. ".png"
    local image_data = nil

    system.with_temporary_directory("pandoc-mermaid", function(tmpdir)
        system.with_working_directory(tmpdir, function()

            local input_file = "diagram.mmd"
            local output_file = "diagram.png"

            local f, err = io.open(input_file, "wb")

            if not f then
                error("一時Mermaidファイルを作成できません: "
                    .. tostring(err))
            end

            f:write(source)
            f:close()

            local exit_code, stdout, stderr =
                system.command(
                    "mmdc.cmd",
                    {
                        "-p",
                        puppetter_config,
                        "-i",
                        "diagram.mmd",
                        "-o",
                        "diagram.png"
                    },
                    ""
                )


            if exit_code ~= false then
                error("mmdcの実行に失敗しました: "
                    .. tostring(stderr))
                return nil
            end

            image_data = read_binary(output_file)
        end)
    end)

    return image_name, image_data
end

function CodeBlock(block)

    if not has_class(block, "mermaid") then
        return nil
    end

    local image_name, image_data = render_mermaid(block.text)

    pandoc.mediabag.insert(
        image_name,
        "image/png",
        image_data
    )

    local image = pandoc.Image(
        { pandoc.Str("Mermaid diagram") },
        image_name
    )

    return pandoc.Para({ image })
end
local function section_number(heading)
  return pandoc.utils.stringify(heading.content):match("^(%d+%.%d+)")
end

function Pandoc(doc)
  local anchors, sections = {}, {}
  doc:walk({
    Header = function(heading)
      local section = section_number(heading)
      anchors[heading.identifier] = section
      if section and heading.level == 2 then
        sections[section] = heading.identifier
      end
    end
  })

  return doc:walk({
    Link = function(link)
      local path, fragment = link.target:match("^([^#]+)#?(.*)$")
      if not path or path:match("^[/\\]") or path:match("^%a[%w+.-]*:") then
        return
      end
      local filename = path:match("[^/\\]+$")
      local chapter, section
      if filename then
        chapter, section = filename:match("^(%d+)_(%d+)_.+%.md$")
      end
      if not chapter then
        return
      end
      local number = chapter .. "." .. section
      local anchor = fragment ~= "" and fragment:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
      end) or sections[number]
      if not anchor or anchors[anchor] ~= number then
        error("Cannot resolve Word section link: " .. link.target)
      end
      link.target = "#" .. anchor
      return link
    end
  })
end

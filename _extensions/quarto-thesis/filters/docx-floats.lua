local function styled(block, name)
  return pandoc.Div({block}, pandoc.Attr("", {}, {["custom-style"] = name}))
end

local function caption(block, name)
  local prefix = block.content[1]
  if not prefix or prefix.t ~= "RawInline" or prefix.format ~= "openxml"
      or not prefix.text:find('w:val="ImageCaption"', 1, true) then
    return nil
  end
  block.content:remove(1)

  -- Keep the number Quarto assigned, and bold its label through the delimiter.
  local label = pandoc.Inlines({})
  while #block.content > 0 and block.content[1].t ~= "Space" do
    label:insert(block.content:remove(1))
  end
  if #label > 0 then block.content:insert(1, pandoc.Strong(label)) end
  return styled(block, name)
end

function Table(panel)
  if FORMAT ~= "docx" or panel.identifier ~= "" or #panel.colspecs ~= 1
      or #panel.head.rows ~= 0 or #panel.foot.rows ~= 0 or #panel.bodies ~= 1 then
    return nil
  end
  local body = panel.bodies[1]
  if #body.head ~= 0 or #body.body ~= 1 or #body.body[1].cells ~= 1 then
    return nil
  end
  local cell = body.body[1].cells[1].contents
  local float = cell[1]
  if not float or #cell ~= 1 or float.t ~= "Div" or #float.content ~= 2 then
    return nil
  end

  -- Quarto wraps simple floats in single-cell layout tables. Lift the content
  -- out of that cell so Word can paginate data rows and repeat the header.
  local first, second = float.content[1], float.content[2]
  if float.identifier:match("^tbl%-") and first.t == "Para" and second.t == "Table" then
    local title = caption(first, "Table Caption")
    if title then
      second.attributes["custom-style"] = "ThesisTable"
      float.content = {title, second}
      return float
    end
  elseif float.identifier:match("^fig%-") and (first.t == "Plain" or first.t == "Para")
      and #first.content == 1 and first.content[1].t == "Image" and second.t == "Para" then
    local title = caption(second, "Image Caption")
    if title then
      float.content = {styled(pandoc.Para(first.content), "Captioned Figure"), title}
      return float
    end
  end
end

function Link(link)
  if FORMAT ~= "docx" or not link.classes:includes("quarto-xref")
      or not link.target:match("^#eq%-") then return nil end
  local number = link.content[#link.content]
  if number and number.t == "Str" and number.text:match("^[A-Z0-9][0-9.]*$") then
    number.text = "(" .. number.text .. ")"
    return link
  end
end

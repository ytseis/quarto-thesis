-- Build font expressions here so YAML names are safely quoted as Typst strings.
local function font_expression(value, key)
  if value == nil then return nil end
  if pandoc.utils.type(value) == "table" and (value.ja ~= nil or value.en ~= nil) then
    if value.ja == nil or value.en == nil then
      error(key .. " requires both ja and en font names")
    end
    local ja = pandoc.utils.stringify(value.ja)
    local en = pandoc.utils.stringify(value.en)
    if ja == "" or en == "" then error(key .. " font names must not be empty") end
    -- Restrict the English font to Latin text so Japanese uses the next font.
    return '((name: ' .. pandoc.json.encode(en) .. ', covers: "latin-in-cjk"), '
      .. pandoc.json.encode(ja) .. ',)'
  end
  if pandoc.utils.type(value) == "table" or pandoc.utils.type(value) == "List" then
    error(key .. " must be a font name or a mapping with ja and en")
  end
  local name = pandoc.utils.stringify(value)
  if name == "" then error(key .. " must not be empty") end
  return "(" .. pandoc.json.encode(name) .. ",)"
end

function Meta(meta)
  -- Prefer thesis font settings while accepting the standard Quarto font keys.
  local fonts = meta.fonts or {}
  local legacy_fonts = meta["thesis-fonts"] or {}
  for _, key in ipairs({"mainfont", "headingfont"}) do
    local role = key == "mainfont" and "main" or "heading"
    local legacy_role = key == "mainfont" and "body" or "heading"
    local value = fonts[role] or legacy_fonts[legacy_role] or meta[key]
    local expression = font_expression(value, "fonts." .. role)
    if expression then
      meta["thesis-" .. key] = pandoc.MetaInlines({pandoc.RawInline("typst", expression)})
    end
  end
  return meta
end

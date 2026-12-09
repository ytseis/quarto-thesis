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

local function set_fonts(meta)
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
end

local function read_scale(value, key)
  if value == nil then return 100 end
  local percent = pandoc.utils.stringify(value):match("^%s*(%d+%.?%d*)%%%s*$")
  local scale = tonumber(percent)
  if not scale or scale <= 0 or scale == math.huge then
    error(key .. " must be a positive percentage")
  end
  return scale
end

local function read_scales(value, role)
  local scales = {}
  for _, language in ipairs({"ja", "en"}) do
    scales[language] = read_scale(value[language], "font-scale." .. role .. "." .. language)
  end
  return scales
end

local function is_japanese(code)
  return (code >= 0x2E80 and code <= 0x9FFF) -- CJK radicals, kana, ideographs and punctuation
    or (code >= 0xF900 and code <= 0xFAFF) -- CJK Compatibility Ideographs
    or (code >= 0xFE10 and code <= 0xFE1F) -- Vertical Forms
    or (code >= 0xFE30 and code <= 0xFE6F) -- CJK Compatibility and Small Form Variants
    or (code >= 0xFF00 and code <= 0xFFEF) -- Halfwidth and Fullwidth Forms
    or (code >= 0x1AFF0 and code <= 0x1B16F) -- Supplementary kana
    or (code >= 0x1F200 and code <= 0x1F2FF) -- Enclosed Ideographic Supplement
    or (code >= 0x20000 and code <= 0x323AF) -- Supplementary CJK ideographs
end

local function scale_text(scales)
  if scales.ja == 100 and scales.en == 100 then return {} end
  return {
    traverse = "topdown",
    Image = function(image) return image, false end,
    Str = function(el)
      local result = pandoc.List()
      local start, previous = 1, nil
      local function append_run(stop)
        if stop <= start then return end
        local scale = scales[previous]
        if scale ~= 100 then
          result:insert(pandoc.RawInline("typst", "#text(size: " .. scale .. "% * 1em)["))
        end
        result:insert(pandoc.Str(el.text:sub(start, stop - 1)))
        if scale ~= 100 then result:insert(pandoc.RawInline("typst", "]")) end
      end
      for offset, code in utf8.codes(el.text) do
        local language = is_japanese(code) and "ja" or "en"
        if previous and ((code >= 0xFE00 and code <= 0xFE0F) or
            (code >= 0xE0100 and code <= 0xE01EF)) then
          language = previous
        end
        if language ~= previous then
          append_run(offset)
          start, previous = offset, language
        end
      end
      append_run(#el.text + 1)
      return result, false
    end,
  }
end

function Pandoc(doc)
  set_fonts(doc.meta)
  local scales = doc.meta["font-scale"] or {}
  local main = read_scales(scales.main or {}, "main")
  local heading = read_scales(scales.heading or {}, "heading")
  if main.ja == 100 and main.en == 100 and heading.ja == 100 and heading.en == 100 then
    return doc
  end

  local body_filter = scale_text(main)
  local heading_filter = scale_text(heading)
  body_filter.traverse = "topdown"
  body_filter.Header = function(header)
    -- The same heading body is rendered in the outline at its local base size.
    return header:walk(heading_filter), false
  end
  doc.blocks = doc.blocks:walk(body_filter)
  return doc
end

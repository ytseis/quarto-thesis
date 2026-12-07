local function mapping(value, key)
  if value == nil then return {} end
  if pandoc.utils.type(value) ~= "table" then
    error(key .. " must be a mapping")
  end
  return value
end

function Meta(meta)
  local caption = mapping(meta.caption, "caption")
  local options = {}
  for _, kind in ipairs({"figure", "table"}) do
    local key = "caption." .. kind
    local entry = mapping(caption[kind], key)
    local align = pandoc.utils.stringify(meta["caption-align"] or caption.align or entry.align or "left")
    local width = pandoc.utils.stringify(meta["caption-width"] or caption.width or entry.width or "auto")
    if align ~= "left" and align ~= "center" and align ~= "right" then
      error(key .. ".align must be left, center, or right")
    end
    if width ~= "auto" then
      local value, unit = width:match("^(%d+%.%d+)([%a%%]+)$")
      if not value then value, unit = width:match("^(%d+)([%a%%]+)$") end
      local number = tonumber(value)
      if not number or number <= 0 or
          (unit ~= "%" and unit ~= "em" and unit ~= "pt") or
          (unit == "%" and number > 100) then
        error(key .. ".width must be auto or a positive length in %, em, or pt (at most 100%)")
      end
    end
    options[kind] = {width = width, align = align}
  end

  if FORMAT == "typst" then
    meta["thesis-caption"] = options
    return meta
  end
  if not FORMAT:match("^html") then return end

  local function css(selector, entry)
    local width = entry.width == "auto" and "fit-content" or entry.width
    return selector .. " { text-align: " .. entry.align .. "; width: " .. width .. "; margin-inline: auto; }"
  end
  local style = "<style>\n" ..
    css("figcaption:not(.quarto-float-tbl, .quarto-subfloat-tbl)", options.figure) .. "\n" ..
    css("figcaption.quarto-float-tbl, figcaption.quarto-subfloat-tbl, table > caption", options.table) ..
    "\n</style>"
  local includes = meta["header-includes"]
  if not includes then
    includes = pandoc.MetaList({})
  elseif pandoc.utils.type(includes) ~= "List" then
    includes = pandoc.MetaList({includes})
  end
  includes:insert(pandoc.MetaBlocks({pandoc.RawBlock("html", style)}))
  meta["header-includes"] = includes
  return meta
end

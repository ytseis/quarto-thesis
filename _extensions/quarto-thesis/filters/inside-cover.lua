-- Convert Pandoc text nodes to plain strings before encoding the cover data.
local function plain_value(value)
  local kind = pandoc.utils.type(value)
  if kind == "Inlines" or kind == "Blocks" then
    return pandoc.utils.stringify(value)
  elseif type(value) == "table" then
    local result = {}
    for key, item in pairs(value) do
      result[key] = plain_value(item)
    end
    return result
  end
  return value
end

function Meta(meta)
  if meta["inside-cover"] == nil then
    error("Missing inside-cover metadata in metadata-files")
  end
  local cover = plain_value(meta["inside-cover"])
  local data = pandoc.json.encode({["inside-cover"] = cover})
  -- Quote the JSON payload as a Typst string before decoding it in the template.
  meta["inside-cover-data"] = pandoc.MetaInlines({
    pandoc.RawInline("typst", "json(bytes(" .. pandoc.json.encode(data) .. "))")
  })
  return meta
end

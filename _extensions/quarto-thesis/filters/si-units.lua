local narrow_space = utf8.char(0x202F)
local prefixes = {
  "Q", "R", "Y", "Z", "E", "P", "T", "G", "M", "k", "h", "da",
  "d", "c", "m", "µ", "μ", "n", "p", "f", "a", "z", "y", "r", "q",
}

local prefixable_symbols = {
  "m", "g", "s", "A", "K", "mol", "cd",
  "rad", "sr", "Hz", "N", "Pa", "J", "W", "C", "V", "F", "Ω", "S",
  "Wb", "T", "H", "°C", "lm", "lx", "Bq", "Gy", "Sv", "kat",
}

local function symbol_character(character)
  return character ~= "" and (character:match("[%w_]") or
    character == "Ω" or character == "µ" or character == "μ" or character == "°")
end

local function character_at(source, position)
  if position > #source then return "" end
  return utf8.char(utf8.codepoint(source, position, position))
end

local function parse_unit(source, start, symbols)
  local position = start
  local factors, tokens = {}, {}
  local grouped = false

  local function symbol_at(index)
    for _, candidate in ipairs(symbols) do
      local boundary = index + #candidate
      if source:sub(index, boundary - 1) == candidate and
          not symbol_character(character_at(source, boundary)) then
        return candidate
      end
    end
  end

  local parse_quotient

  local function parse_factor(sign)
    if source:sub(position, position) == "(" then
      grouped = true
      tokens[#tokens + 1] = "("
      position = position + 1
      if not parse_quotient(sign) or source:sub(position, position) ~= ")" then
        return false
      end
      tokens[#tokens + 1] = ")"
      position = position + 1
      return true
    end

    local symbol = symbol_at(position)
    if not symbol then return false end

    position = position + #symbol
    local exponent = 1
    if source:sub(position, position) == "^" then
      local rest = source:sub(position)
      local notation, integer = rest:match("^(%^%(([+-]?%d+)%))")
      if not notation then notation, integer = rest:match("^(%^([+-]?%d+))") end
      exponent = tonumber(integer)
      if math.type(exponent) ~= "integer" or exponent == math.mininteger then return false end
      position = position + #notation
    end
    factors[#factors + 1] = { symbol = symbol, exponent = exponent * sign }
    tokens[#tokens + 1] = { symbol = symbol, exponent = exponent }
    return true
  end

  local function parse_product(sign)
    while parse_factor(sign) do
      local remainder = source:sub(position)
      local spaces = remainder:match("^ +")
      local dot = remainder:match("^⋅") or remainder:match("^∙")
      local separator = dot or (spaces and symbol_at(position + #spaces) and spaces)
      if not separator then return true end
      tokens[#tokens + 1] = "product"
      position = position + #separator
    end
    return false
  end

  parse_quotient = function(sign)
    if not parse_product(sign) then return false end
    if source:sub(position, position) ~= "/" then return true end
    tokens[#tokens + 1] = "/"
    position = position + 1
    return parse_product(-sign)
  end

  if not parse_quotient(1) then return end

  local following = character_at(source, position)
  if symbol_character(following) or following:match("[/^]") then return end
  return { factors = factors, grouped_tokens = grouped and tokens or nil }, position
end

local function xml_escape(value)
  return value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
end

local function render_unit(unit, product, fraction)
  local inlines = pandoc.Inlines({})
  local function emit(value, superscript)
    if FORMAT == "docx" then
      local vertical = superscript and '<w:vertAlign w:val="superscript"/>' or ""
      inlines:insert(pandoc.RawInline("openxml",
        '<w:r><w:rPr><w:i w:val="0"/><w:iCs w:val="0"/>' .. vertical ..
        '</w:rPr><w:t xml:space="preserve">' .. xml_escape(value) .. '</w:t></w:r>'))
    elseif superscript then
      inlines:insert(pandoc.Superscript({pandoc.Str(value)}))
    else
      inlines:insert(pandoc.Str(value))
    end
  end

  local function emit_factor(factor, sign)
    emit(factor.symbol)
    local exponent = factor.exponent * sign
    if exponent ~= 1 then emit(tostring(exponent):gsub("^-", "−"), true) end
  end

  local function emit_product(items, sign)
    for index, factor in ipairs(items) do
      if index > 1 then emit(product) end
      emit_factor(factor, sign)
    end
  end

  local function emit_normalized()
    local numerator, denominator = {}, {}
    for _, factor in ipairs(unit.factors) do
      local destination = fraction == "per" and factor.exponent < 0 and denominator or numerator
      destination[#destination + 1] = factor
    end

    if #numerator == 0 then emit("1") end
    emit_product(numerator, 1)
    if #denominator > 0 then
      emit("/")
      if #denominator > 1 then emit("(") end
      emit_product(denominator, -1)
      if #denominator > 1 then emit(")") end
    end
  end

  if FORMAT:match("^html") then
    inlines:insert(pandoc.RawInline("html", '<span style="font-style: normal">'))
  elseif FORMAT == "typst" then
    inlines:insert(pandoc.RawInline("typst", '#text(style: "normal")['))
  end
  emit(narrow_space)
  if fraction == "per" and unit.grouped_tokens then
    for _, token in ipairs(unit.grouped_tokens) do
      if type(token) == "table" then
        emit_factor(token, 1)
      else
        emit(token == "product" and product or token)
      end
    end
  else
    emit_normalized()
  end
  if FORMAT:match("^html") then
    inlines:insert(pandoc.RawInline("html", "</span>"))
  elseif FORMAT == "typst" then
    inlines:insert(pandoc.RawInline("typst", "]"))
  end
  return inlines
end

local function is_clock_time(value)
  local hour, minute = value:match("^(%d%d?):([0-5]%d) +[aApP][mM]$")
  if not minute then hour = value:match("^(%d%d?) +[aApP][mM]$") end
  return hour and tonumber(hour) >= 1 and tonumber(hour) <= 12
end

local function quoted_clock_time(inlines, index)
  local quote = inlines[index]
  local before, after = inlines[index - 1], inlines[index + 1]
  if quote.t ~= "Quoted" or quote.quotetype ~= "DoubleQuote" or
      not before or before.t ~= "Str" or before.text:sub(-1) ~= "{" or
      not after or after.t ~= "Str" or after.text:sub(1, 1) ~= "}" then return end
  for _, inline in ipairs(quote.content) do
    if inline.t ~= "Str" and inline.t ~= "Space" then return end
  end
  local value = pandoc.utils.stringify(quote.content)
  if is_clock_time(value) then return '"' .. value .. '"' end
end

local function transform_text(source, symbols, product, fraction)
  local result = pandoc.Inlines({})
  local function append_text(value)
    for text, spaces in value:gmatch("([^ ]*)( *)") do
      if text ~= "" then result:insert(pandoc.Str(text)) end
      for _ = 1, #spaces do result:insert(pandoc.Space()) end
    end
  end

  local scan, pending = 1, 1
  while scan <= #source do
    local first, last = source:find("[+-]?%d+%.?%d*", scan)
    if not first then break end
    local mantissa_end = last
    local exponent = source:sub(last + 1):match("^[eE]([+-]?%d+)")
    if exponent then last = last + 1 + #exponent end
    local following = source:sub(last + 1)
    local spaces = following:match("^ +")
    scan = last + 1
    local previous = first > 1 and source:sub(first - 1, first - 1) or ""
    local clock_time, clock_end, clock_start
    if previous == "{" then
      clock_start = first - 1
      clock_time, clock_end = source:match("^([^{}]+)}()", first)
    elseif first >= 3 and source:sub(first - 2, first - 1) == '{"' then
      clock_start = first - 2
      clock_time, clock_end = source:match('^([^"]+)"}()', first)
    end
    if clock_time and is_clock_time(clock_time) then
      append_text(source:sub(pending, clock_start - 1))
      append_text(clock_time)
      scan = clock_end
      pending = scan
    elseif not previous:match("[%w_.+/%-]") then
      local unit, stop
      if spaces then unit, stop = parse_unit(source, scan + #spaces, symbols) end

      local scientific = exponent and not following:match("^[%w_/^]") and
        not following:match("^%.[%w_]")
      if scientific then
        append_text(source:sub(pending, first - 1))
        local mantissa = source:sub(first, mantissa_end)
        result:insert(pandoc.Str(mantissa .. narrow_space .. "×" .. narrow_space .. "10"))
        local power = exponent:gsub("^%+", ""):gsub("^-", "−")
        result:insert(pandoc.Superscript({pandoc.Str(power)}))
      elseif unit then
        append_text(source:sub(pending, last))
      end
      if unit then
        result:extend(render_unit(unit, product, fraction))
        scan = stop
      end
      if scientific or unit then pending = scan end
    end
  end
  if pending == 1 then return end
  append_text(source:sub(pending))
  return result
end

function Pandoc(doc)
  if not (FORMAT:match("^html") or FORMAT == "typst" or FORMAT == "docx") then return end
  local config = doc.meta["si-units"] or {}
  local symbols = pandoc.List()
  for _, symbol in ipairs(prefixable_symbols) do
    symbols:insert(symbol)
    for _, prefix in ipairs(prefixes) do
      symbols:insert(prefix .. symbol)
    end
  end
  for _, value in ipairs(config.symbols or {}) do
    local symbol = pandoc.utils.stringify(value)
    if symbol ~= "" then symbols:insert(symbol) end
  end
  table.sort(symbols, function(a, b) return #a > #b end)
  local product = pandoc.utils.stringify(config.product or "space")
  local fraction = pandoc.utils.stringify(config.fraction or "per")
  if product ~= "space" and product ~= "bullet" then
    error("si-units.product must be space or bullet")
  end
  if fraction ~= "per" and fraction ~= "exp" then
    error("si-units.fraction must be per or exp")
  end
  local separator = product == "bullet" and "∙" or narrow_space

  doc.blocks = pandoc.Pandoc(doc.blocks):walk({
    traverse = "topdown",
    Link = function(link) return link, false end,
    Inlines = function(inlines)
      local output = pandoc.Inlines({})
      local index = 1
      while index <= #inlines do
        local start = index
        local chunks = {}
        while index <= #inlines do
          local inline = inlines[index]
          local chunk
          if inline.t == "Str" then
            chunk = inline.text
          elseif inline.t == "Space" then
            chunk = " "
          else
            chunk = quoted_clock_time(inlines, index)
          end
          if not chunk then break end
          chunks[#chunks + 1] = chunk
          index = index + 1
        end
        if index == start then
          output:insert(inlines[index])
          index = index + 1
        else
          local converted = transform_text(table.concat(chunks), symbols, separator, fraction)
          if converted then
            output:extend(converted)
          else
            for original = start, index - 1 do output:insert(inlines[original]) end
          end
        end
      end
      return output
    end,
  }).blocks
  return doc
end

local function is_cjk(c)
  return c and (
    (c >= 0x3000 and c <= 0x30FF) or
    (c >= 0x3400 and c <= 0x9FFF) or
    (c >= 0xF900 and c <= 0xFAFF) or
    (c >= 0xFF01 and c <= 0xFF60)
  )
end

function Inlines(inlines)
  for i = #inlines - 1, 2, -1 do
    local prev, cur, next = inlines[i-1], inlines[i], inlines[i+1]
    if cur.t == "SoftBreak"
      and prev.t == "Str" and next.t == "Str" then
      local pos = utf8.offset(prev.text, -1)
      local left = pos and utf8.codepoint(prev.text, pos)
      local right = utf8.codepoint(next.text, 1)
      local sentence_end = left == 0x3002 or left == 0xFF01 or left == 0xFF1F
      local latin_start = next.text:match("^[A-Za-z]")
      if (is_cjk(left) and is_cjk(right)) or (sentence_end and latin_start) then
        inlines:remove(i)
      end
    end
  end
  return inlines
end

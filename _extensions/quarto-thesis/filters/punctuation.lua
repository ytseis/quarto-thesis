function Str(el)
  el.text = el.text:gsub("、", "，"):gsub("。", "．")
  return el
end

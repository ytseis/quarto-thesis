local function convert_equation(equation)
  local delimit = equation.mathtype == "DisplayMath" and "$\n" or "$"
  local ending = equation.mathtype == "DisplayMath" and "\n$" or "$"
  local ok, parsed = pcall(pandoc.read, delimit .. equation.text .. ending, "typst")
  if not ok then
    error("Cannot convert Typst equation: " .. equation.text .. "\n" .. tostring(parsed))
  end

  local paragraph = parsed.blocks[1]
  if #parsed.blocks ~= 1 or paragraph.t ~= "Para" or #paragraph.content ~= 1
      or paragraph.content[1].t ~= "Math" then
    error("Expected one Typst equation: " .. equation.text)
  end
  equation.text = paragraph.content[1].text
  return equation
end

function Pandoc(doc)
  -- Feed Quarto's HTML and Word math renderers before it adds equation numbers.
  if doc.meta["thesis-typst-math"] == true then
    return doc:walk({ Math = convert_equation })
  end
end

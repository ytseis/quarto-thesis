local function box_continued_equations(para)
  local inlines = para.content
  for i = #inlines, 1, -1 do
    local equation = inlines[i]
    local opening, closing = inlines[i - 1], inlines[i + 1]
    -- Quarto emits the numbering and label around the equation even when
    -- typst-render has already converted its Math inline to raw Typst.
    local labeled = opening and opening.t == "RawInline" and opening.format == "typst"
      and opening.text:find("#math.equation(block: true,", 1, true) == 1
      and closing and closing.t == "RawInline" and closing.format == "typst"
      and closing.text:find(" ])<", 1, true) == 1
    local display_math = equation.t == "Math" and equation.mathtype == "DisplayMath"
    local raw_math = equation.t == "RawInline" and equation.format == "typst"
      and (labeled or equation.text:match("^%$%s.+%s%$$"))
    if display_math or raw_math then
      local next_index = i + (labeled and 2 or 1)
      while inlines[next_index] and (inlines[next_index].t == "Space" or inlines[next_index].t == "SoftBreak") do
        next_index = next_index + 1
      end
      -- A blank line ends the Pandoc paragraph, so a separate paragraph keeps its indent.
      if inlines[next_index] then
        local first_index = i - (labeled and 1 or 0)
        local box_start = "#box(width: 100%)["
        -- A natural wrap before the full-width box justifies the preceding line.
        if first_index > 1 then
          box_start = "#linebreak(justify: false)" .. box_start
        end
        if labeled then
          opening.text = box_start .. opening.text
          closing.text = closing.text .. "]"
        else
          inlines:insert(i + 1, pandoc.RawInline("typst", "]"))
          inlines:insert(i, pandoc.RawInline("typst", box_start))
        end
      end
    end
  end
  para.content = inlines
  return para
end

function Pandoc(doc)
  if not quarto.doc.is_format("typst") then return doc end

  -- Group blocks by Quarto input file before applying section layouts.
  local sections = pandoc.List()
  local current = { blocks = pandoc.List() }
  for _, block in ipairs(doc.blocks) do
    -- The book structure filter can emit the appendix marker inside a part Div.
    local appendix_start = false
    if block.t == "Div" and block.classes:includes("quarto-book-part") then
      block:walk({
        RawBlock = function(raw)
          if raw.format == "typst" and raw.text:match("^#show: appendices%.with%(") then
            appendix_start = true
          end
        end
      })
    end
    -- Replace the marker (or its containing Div) with the thesis appendix layout.
    if appendix_start or (block.t == "RawBlock" and block.format == "typst"
          and block.text:match("^#show: appendices%.with%(")) then
      if #current.blocks > 0 then sections:insert(current) end
      current = {
        id = "__appendices",
        blocks = pandoc.List({
          pandoc.RawBlock("typst", "#show: appendix-body")
        })
      }
    elseif current.id == "__appendices" and block.t == "RawBlock"
        and block.format == "typst" and block.text:match("^#heading%(") then
      -- Drop the generated appendix divider heading to avoid a second title.
    else
      if block.t == "RawBlock" and block.format == "html"
          and block.text:match("^<!%-%- quarto%-file%-metadata:") then
        if #current.blocks > 0 then sections:insert(current) end
        current = { blocks = pandoc.List() }
      end
      -- Use the first top-level heading ID so layouts work with translated titles.
      if block.t == "Header" and block.level == 1 and current.id == nil then
        current.id = block.identifier
      end
      current.blocks:insert(block)
    end
  end
  if #current.blocks > 0 then sections:insert(current) end

  local result = pandoc.List()
  local main_started = false
  for _, section in ipairs(sections) do
    if section.id ~= "preface" then
      local wrapper = ({ abstract = "abstract-page", acknowledgment = "acknowledgment",
        references = "references-layout" })[section.id]
      -- Insert the contents once, before the first identified section after the front matter.
      if section.id ~= nil and section.id ~= "abstract" and section.id ~= "acknowledgment" and not main_started then
        result:insert(pandoc.RawBlock("typst", "#thesis-contents()\n#show: main-body"))
        main_started = true
      end
      if wrapper then
        local args = section.id == "references" and "[" or "(title: none)["
        result:insert(pandoc.RawBlock("typst", "#" .. wrapper .. args))
      end
      result:extend(section.blocks)
      if wrapper then result:insert(pandoc.RawBlock("typst", "]")) end
    end
  end
  doc.blocks = result
  return doc:walk({ Para = box_continued_equations })
end

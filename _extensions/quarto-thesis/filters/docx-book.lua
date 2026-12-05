local function chapter_marker(block)
  return block.t == "RawBlock" and block.format == "html"
    and block.text:match("^<!%-%- quarto%-file%-metadata:")
end

local function metadata_para(block)
  return block.t == "Para" and #block.content == 1
    and block.content[1].t == "RawInline" and chapter_marker({
      t = "RawBlock", format = block.content[1].format, text = block.content[1].text
    })
end

function Pandoc(doc)
  if FORMAT ~= "docx" then return end

  local lang = pandoc.utils.stringify(doc.meta.lang or "en"):lower()
  local japanese = lang == "ja" or lang:match("^ja[-_]")
  local chapters = {}
  local current = pandoc.List()
  for _, block in ipairs(doc.blocks) do
    if chapter_marker(block) then
      chapters[#chapters + 1] = current
      current = pandoc.List()
    elseif not metadata_para(block) then
      current:insert(block)
    end
  end
  chapters[#chapters + 1] = current

  local abstract, acknowledgment, body = pandoc.List(), nil, pandoc.List()
  for _, chapter in ipairs(chapters) do
    local heading = chapter:find_if(function(block)
      return block.t == "Header" and block.level == 1
    end)
    if heading then
      local id = heading.identifier
      if id == "abstract" then
        abstract:extend(chapter)
      elseif id == "acknowledgment" then
        acknowledgment = chapter
      elseif id ~= "preface" then
        local number = heading.attributes.number
        if number then
          -- Quarto has resolved cross-references and already inserted the number.
          -- Change the chapter heading's display without changing its bookmark.
          local inlines = heading.content
          local label = tonumber(number) and "Chapter" or "Appendix"
          if label == "Chapter" and inlines[1].text == number and inlines[2].text == ". " then
            inlines:remove(1)
            inlines:remove(1)
          elseif label == "Appendix" and inlines[3] and inlines[3].text == number
              and inlines[4] and inlines[4].t == "Str" then
            for _ = 1, 4 do inlines:remove(1) end
            if inlines[1] and inlines[1].t == "Space" then inlines:remove(1) end
          else
            label = nil
          end
          if label then
            local title = label .. " " .. number
            if japanese then
              title = label == "Chapter" and ("第" .. number .. "章") or ("付録 " .. number)
            end
            heading.content = pandoc.Inlines({
              pandoc.Str(title),
              pandoc.LineBreak(), pandoc.LineBreak()
            }) .. inlines
          end
        end
        body:extend(chapter)
      end
    elseif #body > 0 then
      body:extend(chapter)
    end
  end
  if not acknowledgment or #body == 0 then
    error("The thesis DOCX requires an #acknowledgment chapter and a main chapter.")
  end

  acknowledgment:insert(pandoc.RawBlock("openxml",
    '<w:p><w:pPr><w:pStyle w:val="ThesisBodyStart"/></w:pPr></w:p>'))
  acknowledgment:extend(body)
  abstract:extend(acknowledgment)
  doc.blocks = abstract
  return doc
end

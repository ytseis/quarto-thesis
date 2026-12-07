local titles = {
  ja = { references = "文献", contents = "目次" },
  en = { references = "Bibliography", contents = "Contents" },
}

function Pandoc(doc)
  local lang = pandoc.utils.stringify(doc.meta.lang or "en"):lower()
  local japanese = lang == "ja" or lang:match("^ja[-_]")
  local labels = japanese and titles.ja or titles.en
  if doc.meta["toc-title"] == nil then
    doc.meta["toc-title"] = pandoc.MetaString(labels.contents)
  end
  -- Keep the heading IDs so layout selection, links, and bookmarks remain valid.
  return doc:walk({
    Header = function(heading)
      local title = heading.level == 1 and labels[heading.identifier]
      if title then
        heading.content = pandoc.Inlines({ pandoc.Str(title) })
        return heading
      end
    end
  })
end

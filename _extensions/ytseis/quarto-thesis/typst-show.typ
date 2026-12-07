#import "typst/abstract.typ": abstract-page as layout-abstract-page
#import "typst/acknowledgment.typ": acknowledgment as layout-acknowledgment
#import "typst/contents.typ": contents as layout-contents
#import "typst/body.typ": main-body as layout-main-body
#import "typst/references.typ": references-layout as layout-references-layout
#import "typst/appendix.typ": appendix-body as layout-appendix-body
#import "typst/inside-cover.typ": inside-cover
#import "@preview/cjk-spacer:0.2.1": cjk-spacer

$-- Share typography across the thesis sections while keeping the cover independent.
#let thesis-options = (
  $if(papersize)$
    paper: "$papersize$",
  $endif$
  $if(margin)$
    page-margins: ($for(margin/pairs)$$margin.key$: $margin.value$,$endfor$),
  $endif$
  $if(font-size.main)$
    text-size: $font-size.main$,
  $endif$
  $if(thesis-mainfont)$
    text-font: $thesis-mainfont$,
  $endif$
  $if(thesis-headingfont)$
    heading-font: $thesis-headingfont$,
  $endif$
  $if(font-size.title)$
    title-size: $font-size.title$,
  $endif$
  $if(leading)$
    paragraph-leading: $leading$,
  $endif$
)
#let thesis-section-options = (
  $if(font-size.section)$
    section-size: $font-size.section$,
  $endif$
  $if(font-size.subsection)$
    subsection-size: $font-size.subsection$,
  $endif$
)
#let thesis-chapter-options = (
  $if(margin-above-chapter)$
    chapter-above: $margin-above-chapter$,
  $endif$
  $if(margin-below-chapter)$
    chapter-below: $margin-below-chapter$,
  $endif$
)
$-- Contents controls outline entry spacing separately from prose.
#let thesis-prose-options = (
  $if(spacing)$
    paragraph-gap: $spacing$,
  $endif$
)
#let abstract-page = layout-abstract-page.with(..thesis-options, ..thesis-prose-options)
#let acknowledgment = layout-acknowledgment.with(..thesis-options, ..thesis-prose-options)
#let contents = layout-contents.with(..thesis-options)
#let thesis-japanese = lower("$lang$").replace("_", "-").split("-").first() == "ja"
#let thesis-caption-options = (
  figure-options: (width: $thesis-caption.figure.width$, alignment: $thesis-caption.figure.align$),
  table-options: (width: $thesis-caption.table.width$, alignment: $thesis-caption.table.align$),
)
#let main-body = layout-main-body.with(..thesis-options, ..thesis-prose-options, ..thesis-section-options, ..thesis-chapter-options, japanese: thesis-japanese, reset-counters: true,
  section-numbering: "$section-numbering$", caption-options: thesis-caption-options)
#let references-layout = layout-references-layout.with(..thesis-options, ..thesis-prose-options, ..thesis-section-options)
#let appendix-body = layout-appendix-body.with(..thesis-options, ..thesis-prose-options, ..thesis-section-options, ..thesis-chapter-options, japanese: thesis-japanese, reset-counters: true, caption-options: thesis-caption-options)

#let thesis-contents() = {
  $if(toc)$
    contents(
      title: if thesis-japanese { [目次] } else { [Contents] },
      $if(toc-depth)$
        outline-depth: $toc-depth$,
      $endif$
    )
  $endif$
}

#show: body => {
  let cover-data = $inside-cover-data$
  let cover = cover-data.at("inside-cover")
  let language = cover.at("language")
  let suffix = if language == "ja" { "ja" } else { "en" }
  let title = cover.at("title-" + suffix)
  let title-separator = if suffix == "ja" { "" } else { " " }
  set document(
    title: if type(title) == array { title.join(title-separator) } else { title },
    author: cover.at("author-" + suffix),
  )
  $if(lang)$
    set text(lang: "$lang$")
  $endif$
  page(paper: "a4", margin: (x: 1.25in, y: 0.75in), numbering: none, header: none, footer: none)[
    #inside-cover(metadata: cover-data, [])
  ]
  counter(page).update(1)

  show table: it => {
    let fields = it.fields()
    let children = fields.remove("children")
    let _ = fields.remove("label", default: none)
    let top = children.at(0, default: none)
    let bottom = children.at(-1, default: none)
    let has-top = top != none and top.func() == table.hline and top.fields().at("y", default: auto) in (auto, 0)
    let has-bottom = bottom != none and bottom.func() == table.hline and bottom.fields().at("y", default: auto) == auto
    if has-top and has-bottom { return it }
    if not has-top { children.insert(0, table.hline(y: 0)) }
    if not has-bottom { children.push(table.hline()) }
    table(..fields, ..children)
  }

  $-- Keep the cover independent of the link color used in the thesis sections.
  $if(link)$
    show link: set text(fill: $link$)
  $endif$

  cjk-spacer(body)
}

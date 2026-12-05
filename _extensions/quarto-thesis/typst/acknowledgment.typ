#import "defaults.typ" as defaults

#let line-spacing = 1em
#let paragraph-spacing = 1em
#let first-line-indent = 1em
#let title-align = left
#let title-gap = 1em
#let title-above-gap = 4em

#let acknowledgment(
  body,
  title: [Acknowledgment],
  paper: "a4",
  page-margins: defaults.page-margins,
  paragraph-leading: none,
  paragraph-gap: paragraph-spacing,
  text-size: defaults.text-size,
  text-font: none,
  heading-font: none,
  title-size: defaults.title-size,
) = {
  set page(paper: paper, margin: page-margins, numbering: "i", number-align: bottom + center)
  set text(size: text-size, weight: defaults.weight-main)
  set text(..if text-font == none { (:) } else { (font: text-font) })
  show heading: set text(weight: defaults.weight-heading, ..if heading-font == none { (:) } else { (font: heading-font) })
  if paragraph-leading != none { set par(leading: paragraph-leading) }
  set par(leading: if paragraph-leading == none { line-spacing } else { paragraph-leading }, spacing: paragraph-gap, first-line-indent: first-line-indent, justify: true)
  show heading.where(level: 1): it => {
    align(title-align, text(size: title-size, weight: defaults.weight-heading, it.body))
    v(title-gap)
  }
  v(title-above-gap)
  if title != none { heading(numbering: none, title) }
  body
  pagebreak()
}

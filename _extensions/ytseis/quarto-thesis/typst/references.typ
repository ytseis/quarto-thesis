#import "defaults.typ" as defaults

#let line-spacing = 1em
#let paragraph-spacing = 1em
#let hanging-indent = 1.5em
#let title-align = left
#let title-above-gap = 4em
#let title-gap = 2em

#let references-layout(
  body,
  paper: "a4",
  page-margins: defaults.page-margins,
  paragraph-leading: none,
  paragraph-gap: paragraph-spacing,
  text-size: defaults.text-size,
  text-font: none,
  heading-font: none,
  title-size: defaults.title-size,
  section-size: defaults.section-size,
  subsection-size: defaults.subsection-size,
) = {
  set page(paper: paper, margin: page-margins, numbering: "1", number-align: bottom + center)
  set text(size: text-size, weight: defaults.weight-main)
  set text(..if text-font == none { (:) } else { (font: text-font) })
  show heading: set text(weight: defaults.weight-heading, ..if heading-font == none { (:) } else { (font: heading-font) })
  if paragraph-leading != none { set par(leading: paragraph-leading) }
  set par(
    leading: if paragraph-leading == none { line-spacing } else { paragraph-leading },
    spacing: paragraph-gap,
    first-line-indent: 0pt,
    hanging-indent: hanging-indent,
    justify: true,
  )
  set heading(numbering: none)
  show heading: set par(first-line-indent: 0pt, hanging-indent: 0pt)
  show heading.where(level: 1): it => {
    align(title-align, text(size: title-size, weight: defaults.weight-heading, it.body))
    v(title-gap)
  }
  show heading.where(level: 2): set text(size: section-size)
  show heading.where(level: 3): set text(size: subsection-size)
  set bibliography(title: none)
  show bibliography: set block(above: 0pt)
  pagebreak(weak: true)
  v(title-above-gap)
  body
  pagebreak(weak: true)
}

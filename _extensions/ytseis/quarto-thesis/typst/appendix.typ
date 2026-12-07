#import "defaults.typ" as defaults
#import "body.typ": caption-layout

#let line-spacing = 0.8em
#let paragraph-spacing = 0.8em
#let first-line-indent = 1em

#let appendix-body(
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
  reset-counters: true,
  japanese: false,
  chapter-above: defaults.chapter-above,
  chapter-below: defaults.chapter-below,
  caption-options: (:),
) = {
  set page(paper: paper, margin: page-margins, numbering: "1", number-align: bottom + center)
  counter(heading).update(0)
  state("appendix-state", none).update(true)
  set text(size: text-size, weight: defaults.weight-main)
  set text(..if text-font == none { (:) } else { (font: text-font) })
  show heading: set text(weight: defaults.weight-heading, ..if heading-font == none { (:) } else { (font: heading-font) })
  if paragraph-leading != none { set par(leading: paragraph-leading) }
  set par(
    leading: if paragraph-leading == none { line-spacing } else { paragraph-leading },
    spacing: paragraph-gap,
    first-line-indent: (amount: first-line-indent, all: japanese),
    justify: true,
  )
  show heading: set par(first-line-indent: (amount: first-line-indent, all: false))
  show figure: set par(first-line-indent: (amount: first-line-indent, all: false))
  show table: set par(first-line-indent: (amount: first-line-indent, all: false))
  show list: set par(first-line-indent: (amount: first-line-indent, all: false))
  show enum: set par(first-line-indent: (amount: first-line-indent, all: false))
  show terms: set par(first-line-indent: (amount: first-line-indent, all: false))
  let appendix-numbering(n) = {
    let letter = numbering("A", n)
    if japanese {
      text(cjk-latin-spacing: none)[付録#letter]
    } else {
      [Appendix #letter]
    }
  }
  set heading(numbering: "A.1")
  show heading.where(level: 1, numbering: "A.1"): set heading(numbering: appendix-numbering)
  show heading.where(level: 1): it => {
    set text(size: title-size, weight: defaults.weight-heading)

    pagebreak(weak: true)
    if reset-counters and it.numbering != none {
      counter(figure.where(kind: image)).update(0)
      counter(figure.where(kind: table)).update(0)
      counter(figure.where(kind: "quarto-float-fig")).update(0)
      counter(figure.where(kind: "quarto-float-tbl")).update(0)
      counter(math.equation).update(0)
    }
    v(chapter-above)
    block(
      above: 0pt,
      below: chapter-below,
      [
        #if it.numbering != none [
          #context counter(heading).display(appendix-numbering)
          #linebreak()
          #linebreak()
        ]
        #it.body
      ],
    )
  }
  show heading.where(level: 2): set text(size: section-size)
  show heading.where(level: 3): set text(size: subsection-size)
  set math.equation(numbering: n => numbering("(A.1)", counter(heading).get().first(), n))
  set figure(numbering: n => numbering("A.1", counter(heading).get().first(), n))
  show figure: set align(center)
  if caption-options == (:) { body } else { caption-layout(body, ..caption-options) }
  pagebreak(weak: true)
}

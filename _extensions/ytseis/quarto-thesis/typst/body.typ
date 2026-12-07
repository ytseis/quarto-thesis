#import "defaults.typ" as defaults

#let line-spacing = 0.8em
#let paragraph-spacing = 0.8em
#let first-line-indent = 1em

#let caption-layout(body, figure-options: (width: auto, alignment: left), table-options: (width: auto, alignment: left)) = {
  set figure.caption(separator: [#h(1em)])
  show figure.caption: it => {
    let options = if it.kind in (table, "quarto-float-tbl") { table-options } else { figure-options }
    align(center, block(width: options.width, {
      set align(options.alignment)
      set par(first-line-indent: 0pt, justify: false)
      v(0.5em)
      context {
        if it.supplement != none {
          text(weight: "bold", it.supplement)
          if it.numbering != none { [~] }
        }
        if it.numbering != none {
          text(weight: "bold", it.counter.display(it.numbering))
        }
        it.separator
        it.body
      }
    }))
  }
  body
}

#let main-body(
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
  section-numbering: "1.1",
  reset-counters: true,
  japanese: false,
  chapter-above: defaults.chapter-above,
  chapter-below: defaults.chapter-below,
  caption-options: (:),
) = {
  set page(paper: paper, margin: page-margins, numbering: "1", number-align: bottom + center)
  counter(page).update(1)
  set text(size: text-size, weight: defaults.weight-main)
  set text(..if text-font == none { (:) } else { (font: text-font) })
  show heading: set text(weight: defaults.weight-heading, ..if heading-font == none { (:) } else {
    (font: heading-font)
  })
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
  let chapter-numbering(n) = if japanese { [第#(n)章] } else { [Chapter #n] }
  set heading(numbering: section-numbering)
  show heading.where(level: 1, numbering: section-numbering): set heading(numbering: chapter-numbering)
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
          #context counter(heading).display(chapter-numbering)
          #linebreak()
          #linebreak()
        ]
        #it.body
        #v(-text-size)
      ],
    )
  }
  show heading.where(level: 2): set text(size: section-size)
  show heading.where(level: 3): set text(size: subsection-size)
  show heading.where(level: 2): it => {
    v(text-size)
    it
  }
  show heading.where(level: 2).or(heading.where(level: 3)): it => {
    it
    v(text-size)
  }
  set math.equation(numbering: n => numbering("(1.1)", counter(heading).get().first(), n))
  set figure(numbering: n => numbering("1.1", counter(heading).get().first(), n))
  show figure: set align(center)
  show figure: it => {
    v(1em)
    it
  }
  caption-layout(body, ..caption-options)
  pagebreak(weak: true)
}

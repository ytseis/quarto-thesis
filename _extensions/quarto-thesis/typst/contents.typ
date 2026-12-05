#import "defaults.typ" as defaults

#let title-align = left
#let title-gap = 2em
#let title-above-gap = 4em
#let entry-spacing = 1em
#let level-one-entry-spacing = 2em
#let number-gap = 1em
#let depth = 3

#let contents(
  title: [Contents],
  outline-depth: depth,
  paper: "a4",
  page-margins: defaults.page-margins,
  paragraph-leading: none,
  text-size: defaults.text-size,
  text-font: none,
  heading-font: none,
  title-size: defaults.title-size,
) = {
  // page setup
  set page(paper: paper, margin: page-margins, numbering: "i", number-align: bottom + center)

  // font setup
  set text(size: text-size, weight: defaults.weight-main)
  set text(..if text-font == none { (:) } else { (font: text-font) })

  // heading setup
  show heading: set text(weight: defaults.weight-heading, ..if heading-font == none { (:) } else {
    (font: heading-font)
  })

  // paragraph setup
  if paragraph-leading != none { set par(leading: paragraph-leading) }
  set par(first-line-indent: 0pt)

  // spacing
  show outline.entry: set block(above: entry-spacing, below: entry-spacing)
  show outline.entry.where(level: 1): set text(
    weight: defaults.weight-heading,
    ..if heading-font == none { (:) } else { (font: heading-font) },
  )

  // タイトル
  v(title-above-gap)
  {
    set text(
      size: title-size,
      weight: defaults.weight-heading,
      ..if heading-font == none { (:) } else { (font: heading-font) },
    )
    block(above: 0pt, below: title-gap, width: 100%, align(title-align, title))
  }

  context {
    let headings = query(heading).filter(it => (
      it.outlined and (outline-depth == none or it.level <= outline-depth)
    ))
    let numbered-headings = headings.filter(it => it.numbering != none and it.level <= 2)
    let first-location = if headings.len() > 0 { headings.first().location() }
    let number-width = numbered-headings.fold(0pt, (width, it) => {
      let number = numbering(it.numbering, ..counter(heading).at(it.location()))
      if it.level == 1 {
        number = text(
          weight: defaults.weight-heading,
          ..if heading-font == none { (:) } else { (font: heading-font) },
          number,
        )
      }
      calc.max(width, measure(number).width)
    })
    let has-chapter-numbers = numbered-headings.any(it => it.level == 1)

    show outline.entry: set outline.entry(fill: repeat([．])) if text.lang == "ja"
    show outline.entry.where(level: 1): set outline.entry(fill: none)

    // Share a right-aligned number column without adding a second indent for
    // sections. Deeper entries still use Typst's automatic indentation.
    show outline.entry: it => {
      let location = it.element.location()
      let above = if location == first-location {
        0pt
      } else if it.level == 1 {
        level-one-entry-spacing
      } else {
        entry-spacing
      }
      set block(above: above, below: entry-spacing)
      let prefix = it.prefix()
      let gap = number-gap
      if prefix != none and it.level == 1 {
        if text.lang == "ja" and state("appendix-state", none).at(location) == true {
          let letter = numbering("A", counter(heading).at(location).first())
          prefix = box(width: number-width)[付録#letter]
        } else {
          prefix = box(width: number-width, align(right, prefix))
        }
      } else if prefix != none and it.level == 2 and has-chapter-numbers {
        prefix = box(width: 0pt, move(dx: -(measure(prefix).width + gap), box(prefix)))
        gap = 0pt
      }
      link(location, it.indented(prefix, it.inner(), gap: gap))
    }
    outline(title: none, depth: outline-depth, indent: auto)
  }
  pagebreak()
}

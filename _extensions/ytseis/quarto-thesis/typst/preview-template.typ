// Tinymistのプレビューはこのファイルを開いて起動してください。
// 共通体裁は _quarto.yml で指定し、Quarto renderで確認してください。
// 単独プレビューは layout/defaults.typ の共通既定値を使います。
// 各レイアウト固有の描画処理は _extensions/ytseis/quarto-thesis/typst/ を編集します。
// このファイルには確認用の文章だけを置いています。
#import "acknowledgment.typ": acknowledgment
#import "abstract.typ": abstract-page
#import "contents.typ": contents
#import "body.typ": main-body
#import "references.typ": references-layout
#import "appendix.typ": appendix-body

#set table(
  stroke: (x: none),
)

#abstract-page[
  #lorem(100)
]

#acknowledgment[

  #lorem(100)
]

#contents()

#main-body[

  = Introduction

  == Background

  #lorem(100)

  === Research questions

  #lorem(60)

  == Objectives

  #lorem(60)

  = Methods

  #lorem(80)

  == Model

  #lorem(20)

  $ y_t = alpha + beta x_t + epsilon_t $

  Example of citation: @sample-paper and @sample-book.
  #lorem(20)

  $ y_t = alpha + beta x_t + epsilon_t $ <eq:2.2>

  #lorem(60)

  #lorem(20) and @eq:2.2 #lorem(20)

  #figure(
    table(
      columns: 3,
      [Parameter], [Value], [Unit],
      [Sample size], [100], [observations],
      [Time step], [0.1], [s],
    ),
    caption: [Example table for checking spacing and captions. #lorem(20)],
  )

  #figure(
    rect(width: 80%, height: 4cm),
    caption: [Example figure for checking spacing and captions. #lorem(20)],
  )

  = Conclusion

  #lorem(100)
]

// Embed sample references so this preview opens without a separate .bib file.
#let preview-bib = "
@article{sample-paper,
  author       = {Example, Alice and Sample, Ben},
  title        = {A Comparison of Broadband Seismic Stations},
  journaltitle = {Journal of Example Geophysics},
  year         = {2024},
  volume       = {12},
  number       = {3},
  pages        = {101--115},
}

@book{sample-book,
  author    = {Sample, Ben},
  title     = {An Introduction to Seismic Data Analysis},
  publisher = {Example Press},
  year      = {2022},
}
"

#references-layout[
  #heading(numbering: none)[References]
  #bibliography(bytes(preview-bib), title: none, full: true)
]

#appendix-body[
  = Supplementary Materials

  #lorem(80)

  == Additional model

  $ y = alpha + beta x $

  #figure(
    table(
      columns: 2,
      [Parameter], [Value],
      [Sample size], [100],
    ),
    caption: [Supplementary table.],
  )
]

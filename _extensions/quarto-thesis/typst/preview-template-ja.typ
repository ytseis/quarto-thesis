#import "abstract.typ": abstract-page
#import "acknowledgment.typ": acknowledgment
#import "contents.typ": contents
#import "body.typ": main-body
#import "references.typ": references-layout
#import "appendix.typ": appendix-body

#set text(lang: "ja")
#set table(stroke: (x: none))

#let fonts = (
  text-font: "Noto Serif JP",
  heading-font: "Noto Sans JP",
)

#abstract-page(title: [要旨], ..fonts)[
  本文書では、Quartoを用いて学位論文を作成するためのテンプレートの使用方法を示す。
]

#acknowledgment(title: [謝辞], ..fonts)[
  本テンプレートの作成にあたり、OpenAIのCodexを使用させていただきました。
  中表紙の体裁は、東北大学大学院理学研究科地球物理学専攻の「修士論文提出要領」および、「中表紙様式について」を参考にさせていただきました。
]

#contents(title: [目次], ..fonts)

#main-body(japanese: true, reset-counters: true, ..fonts)[
  = 序論

  == 背景

  本テンプレートは、[Quarto](https://quarto.org/)を用いて学位論文を執筆するために作成された。
  Quartoはオープンソースの科学技術文書作成ツールであり、Markdownで記述されたテキストファイルからHTMLやPDF、MS Wordなどの形式で、reproducibleな文書やプレゼンテーション、ウェブサイトなどを作成できる [@quarto]。
  本体はテキストファイルであるため軽量で、Gitなどのバージョン管理ツールによる管理が容易である。
  校閲の際にはDOCX形式で出力し、MS WordやGoogleドキュメントなどのワープロソフトを使用すると便利である。
  提出用のPDFは、Typstによって体裁を整えて出力することができ、Typstのリアルタイムプレビューを用いることで、体裁の調整を容易に行える。
  さらに、HTMLでの出力はPDFよりも見やすく、Webでの公開や翻訳などに適している。

  == 本文書の目的

  本文書では、`quarto-thesis`を用いた学位論文の執筆と出力の手順を示す。

  = 本文

  == 数式

  数式の表示の例を示す。
  ここではLaTeXではなくTypstで記述されていることに注意されたい。

  $ y = a x^2 + b x + c $ <eq:model>

  @eq:model は、二次関数の一般形を表す。
  @tbl:example に表の例を、@fig:example に図の例を示す。

  #figure(
    table(
      columns: 3,
      [Left], [Center], [Right],
      [1], [2], [3],
    ),
    caption: [表の例],
  ) <tbl:example>

  #figure(
    rect(width: 80%, height: 4cm),
    caption: [図の例],
  ) <fig:example>

]

// 架空の文献を埋め込み、プレビューを単独でコンパイルできるようにする。
#let preview-bib = "
@software{quarto,
  author = {Allaire, J.J. and Teague, Charles and Scheidegger, Carlos and Xie, Yihui and Dervieux, Christophe and Woodhull, Gordon},
  title   = {Quarto},
  version = {1.11},
  date    = {2026-11-02},
  doi     = {10.5281/zenodo.5960048},
  url     = {github.com/quarto-dev/quarto-cli},
}
"

#references-layout(..fonts)[
  #heading(numbering: none)[文献]
  #bibliography(bytes(preview-bib), title: none, full: true)
]

#appendix-body(japanese: true, reset-counters: true, ..fonts)[
  = 1つ目の付録について

  == はじめに

  これは付録である。
]

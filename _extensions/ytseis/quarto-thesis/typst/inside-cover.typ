// YAML の配列を、明示的な改行を含むコンテンツに変換する。
#let lines(value) = if type(value) == array {
  value.map(line => [#line]).join(linebreak())
} else {
  value
}

// 和文表紙の位置を基準に、論文種別と主題目の先頭行を揃える。
#let place-cover-heading(thesis-type, title) = {
  place(top + center, dy: 52.2pt)[#text(top-edge: 0.8em, thesis-type)]
  place(top + center, dy: 117.3pt, title)
}

// 5行分の高さを確保し、委員数によらず見出しの位置を固定する。
#let committee-roster(heading, columns, alignments, members, column-gutter: 0pt) = {
  let row-count = 5
  let padded = members + (([],) * columns,) * (row-count - members.len())
  set text(size: 16pt)
  place(bottom + center, dy: -5em)[
    #set block(spacing: 0pt)
    #block(height: 1.25em)[#align(center + horizon, heading)]
    #v(0.25em)
    #move(dx: 1em, grid(
      columns: columns,
      rows: (1.15em,) * row-count,
      column-gutter: column-gutter,
      row-gutter: 0.35em,
      inset: 0pt,
      align: alignments,
      ..padded.flatten(),
    ))
  ]
}

// 審査委員を姓、名、職位、備考の4列で表示する。
#let show-committee(committee) = committee-roster(
  [論文審査委員],
  4,
  (left, right, left, left),
  committee.map(member => (
    member.family,
    member.given,
    member.position,
    if "misc" in member { "（" + member.misc + "）" } else { "" },
  )),
  column-gutter: (0.8em, 1em, 1em),
)

#let show-committee-en(committee) = committee-roster(
  [Thesis Committee Members],
  1,
  left,
  committee.map(member => {
    let misc = if "misc" in member { " (" + member.misc + ")" } else { "" }
    (member.position + " " + member.name + misc,)
  }),
)

#let inside-cover-ja(metadata: none, body) = {
  let metadata = metadata.at("inside-cover")
  let title-ja = metadata.at("title-ja")
  let title-en = metadata.at("title-en")
  let affiliation-ja = metadata.at("affiliation-ja")
  let author-ja = metadata.at("author-ja")
  let committee = metadata.at("committee-ja")
  let year-ja = metadata.at("year-ja")
  let font-main = (
    (name: "New Computer Modern", covers: "latin-in-cjk"),
    "Noto Serif JP",
  )

  set text(
    lang: "ja",
    font: font-main,
    size: 16pt,
  )
  set align(center)
  set math.equation(numbering: none)

  // 和文題目と英文題目を表示する。
  let show-title(title-ja, title-en) = {
    set text(size: 18pt)
    let entitle = box(inset: (x: 0.5em, y: 0.1em))[
      #align(center)[
        #lines(title-en)
      ]
    ]

    [
      #text(top-edge: 0.8em, lines(title-ja))
      $
        lr(
          [
            #box(baseline: (at: horizon, shift: -0.25em))[
              #entitle
            ]
          ]
        )
      $
    ]
  }

  [
    #place-cover-heading(
      metadata.at("thesis-type-ja", default: "修士論文"),
      show-title(title-ja, title-en),
    )
    // ページ本文領域の下端を基準に、各欄を固定する。
    #place(bottom + center, dy: -16.5em)[
      #lines(affiliation-ja)
      #v(1.85em)
      #author-ja
    ]
    #show-committee(committee)
    #place(bottom + center, dy: -1em)[#year-ja]
  ]
}

#let inside-cover-enja(
  metadata: none,
  body,
) = {
  let metadata = metadata.at("inside-cover")
  let title-en = metadata.at("title-en")
  let title-ja = metadata.at("title-ja")
  let author-en = metadata.at("author-en")
  let author-ja = metadata.at("author-ja")
  let affiliation-ja = metadata.at("affiliation-ja")
  let committee = metadata.at("committee-ja")
  let year-en = metadata.at("year-en")
  let year-ja = metadata.at("year-ja")

  let font-main = (
    (name: "New Computer Modern", covers: "latin-in-cjk"),
    "Noto Serif JP",
  )

  set text(
    lang: "en",
    font: font-main,
    size: 16pt,
  )
  set align(center)
  set math.equation(numbering: none)

  let show-title(title-en, title-ja) = {
    set text(size: 18pt)
    let jatitle = {
      set text(font: font-main)
      box(inset: (x: 0.5em, y: 0.1em))[
        #align(center)[#lines(title-ja)]
      ]
    }
    [
      #lines(title-en)
      $
        lr(
          [
            #box(baseline: (at: horizon, shift: -0.25em))[
              #jatitle
            ]
          ]
        )
      $
    ]
  }

  [
    #v(2em)
    #metadata.at("thesis-type-en", default: "Master's Thesis")
    #linebreak()
    #metadata.at("thesis-type-ja", default: "修士論文")
    #v(2em)
    #show-title(title-en, title-ja)
    // ページ本文領域の下端を基準に、各欄を固定する。
    #place(bottom + center, dy: -16.5em)[
      #lines(affiliation-ja)
      #v(0.5em)
      #author-en
      #linebreak()
      #author-ja
    ]
    #show-committee(committee)
    #place(bottom + center, dy: -1em)[#year-en#linebreak()#year-ja]
  ]
}

// author-en (author-ja), affiliation-en, committee-en
#let inside-cover-enen(
  metadata: none,
  body,
) = {
  let metadata = metadata.at("inside-cover")
  let title-en = metadata.at("title-en")
  let title-ja = metadata.at("title-ja")
  let author-en = metadata.at("author-en")
  let author-ja = metadata.at("author-ja")
  let affiliation-en = metadata.at("affiliation-en")
  let committee-en = metadata.at("committee-en")
  let year-en = metadata.at("year-en")

  let font-main = (
    (name: "New Computer Modern", covers: "latin-in-cjk"),
    "Noto Serif JP",
  )

  set text(
    lang: "en",
    font: font-main,
    size: 16pt,
  )
  set align(center)
  set math.equation(numbering: none)

  let show-title(title-en, title-ja) = {
    set text(size: 18pt)
    let jatitle = {
      set text(font: font-main)
      box(inset: (x: 0.5em, y: 0.1em))[
        #align(center)[#lines(title-ja)]
      ]
    }
    [
      #text(top-edge: 0.8em, lines(title-en))
      $
        lr(
          [
            #box(baseline: (at: horizon, shift: -0.25em))[
              #jatitle
            ]
          ]
        )
      $
    ]
  }

  [
    #place-cover-heading(
      metadata.at("thesis-type-en", default: "Master's Thesis"),
      show-title(title-en, title-ja),
    )
    // ページ本文領域の下端を基準に、各欄を固定する。
    #place(bottom + center, dy: -15.5em)[
      #author-en
      #linebreak()
      （#author-ja）
      #v(0.5em)
      #lines(affiliation-en)
    ]

    #show-committee-en(committee-en)
    #place(bottom + center, dy: -1em)[#year-en]
  ]
}

// 本文の lang とは独立して、表紙の言語と配置を選ぶ。
#let inside-cover(metadata: none, body) = {
  let language = metadata.at("inside-cover").at("language")
  assert(
    language in ("ja", "enja", "enen"),
    message: "inside-cover.language must be ja, enja, or enen",
  )
  if language in "ja" {
    inside-cover-ja(metadata: metadata, body)
  } else if language == "enja" {
    inside-cover-enja(metadata: metadata, body)
  } else if language == "enen" {
    inside-cover-enen(metadata: metadata, body)
  }
}

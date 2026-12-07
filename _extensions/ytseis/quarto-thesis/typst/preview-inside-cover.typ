#import "inside-cover.typ": inside-cover

#let metadata = yaml("/_metadata.yml")

#page(paper: "a4", margin: (x: 1.25in, y: 0.75in), numbering: none)[
  #inside-cover(metadata: metadata, [])
]

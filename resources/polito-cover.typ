#import "../template/src/lib.typ": balance

// Cover layout inspired by Giacomo Bertelli's polito-thesis 0.1.3 (MIT-0):
// https://typst.app/universe/package/polito-thesis
// polito.png is copied unchanged from that package and belongs to PoliTO.
#let polito-cover(
  academic-year: "2025/2026",
  specialization: "",
  title: [],
  defense-date: datetime(year: 2026, month: 12, day: 1),
  name: "",
  lab: "",
  supervisor: [],
  jury: (:),
) = {
  // set page(margin: (top: 20mm, bottom: 24mm, x: 30mm), header: none, footer: none, numbering: none)
  // set text(font: "New Computer Modern", size: 14pt, fill: black)
  set par(justify: false, first-line-indent: 0pt, leading: 0.65em)
  set align(center)

  image("imgs/polito.png", width: 75mm, alt: "Politecnico di Torino seal")
  v(1fr)
  text(1.5em)[Politecnico di Torino]
  v(1fr)
  specialization
  parbreak()
  [A.Y. #academic-year #sym.dot.c #defense-date.display("[month repr:long] [year]")]
  parbreak()

  v(1fr)
  box(
      width: 15cm,
      balance(smallcaps(text(title, size: 2em, weight: "bold"))),
    )
  v(3fr)
  grid(
    columns: (1fr, 1fr),
    column-gutter: 20mm,
    align(left)[
      #smallcaps(text(weight: "bold")[Supervisors])
      #parbreak()
      #text(supervisor)
    ],
    align(left)[
      #smallcaps(text(weight: "bold")[Candidate])
      #parbreak()
      #text(name)
    ],
  )
  v(1fr)
  grid(
    columns: (1fr, 1fr, 1fr),
    align: center + horizon,
    image("../template/src/assets/inp-logo.svg", height: 19mm, alt: "Grenoble INP logo"),
    image("../template/src/assets/uga-logo.svg", height: 19mm, alt: "Université Grenoble Alpes logo"),
    image("imgs/inria-logo.svg", width: 32mm, alt: "Inria logo"),
  )

  // Preserve the original cover's following blank verso and page positions.
  pagebreak(to: "odd", weak: true)
}

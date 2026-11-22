#import "template/src/lib.typ": split-bibliography, template
#import "resources/polito-cover.typ": polito-cover
#import "abstract.typ": abstract-en, abstract-fr
#import "acknowledgements.typ": acknowledgements

#show: template.with(
  cover-renderer: polito-cover.with(academic-year: "2025/2026"),
  specialization: "Master's Degree in Computer Engineering",
  title: [Performance Analysis and CUDA Acceleration of the Open Source Software "HAWEN"],
  defense-date: datetime(year: 2026, month: 12, day: 1),
  name: "Eduard Antonovic Occhipinti",
  lab: "INRIA",
  supervisor: [
    Christophe Picard \
    Florian Faucher \
    Marc Fuentes \
    Riccardo Cantoro \
],
  jury: (
    president: "Sergi Pujades",
    members: ("Christophe Picard", "Florian Faucher"),
  ),
  abstract: (en: abstract-en, fr: abstract-fr),
  acknowledgements: acknowledgements,
  bibliographies: split-bibliography(yaml("works.yaml"), prefix: "x-"),
  list-of-figures: true,
  list-of-listings: true,
  list-of-tables: true,
  glossary-entries: yaml("glossarium.yaml"),
)

#set math.mat(column-gap: 1em, delim: "[")
#set math.vec(delim: "[")

#include "chapters/introduction.typ"

#include "chapters/sota.typ"

#include "chapters/theory.typ"

#include "chapters/implementation.typ"

#include "chapters/evaluation.typ"

#include "chapters/conclusion.typ"

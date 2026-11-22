#import "template/src/lib.typ": split-bibliography, template
#import "resources/polito-cover.typ": polito-cover
#import "resources/math-alt.typ": describe-equations
#import "abstract.typ": abstract-en, abstract-fr
#import "acknowledgements.typ": acknowledgements
#import "@preview/codly:1.3.0": codly
#import "@preview/codly-languages:0.1.8": codly-languages

#show outline.entry: describe-equations

// Codly uses a custom figure for each referenceable code line. Apply the
// source text within each raw block, since a listing can contain two blocks.
#show figure.where(kind: raw): listing => {
  if not listing.has("label") { return listing }
  show raw.where(block: true): raw-block => {
    raw-block.lines.fold(raw-block, (body, line) => {
      let target = label(str(listing.label) + ":" + str(line.number))
      let source = line.text.trim()
      show target: set figure(alt: if source == "" { "Blank line" } else { source })
      body
    })
  }
  listing
}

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

#show: describe-equations

// The language name already identifies the code. Keep its icon decorative.
#codly(languages: {
  let languages = (:)
  for (key, language) in codly-languages {
    languages.insert(key, if "icon" in language {
      language + (icon: pdf.artifact(language.icon))
    } else { language })
  }
  languages
})

#show figure.where(kind: "__codly-end-block"): set figure(alt: "End of code listing")

#include "chapters/introduction.typ"

#include "chapters/sota.typ"

#include "chapters/theory.typ"

#include "chapters/implementation.typ"

#include "chapters/evaluation.typ"

#include "chapters/conclusion.typ"

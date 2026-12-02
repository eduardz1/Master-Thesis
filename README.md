# Master-Thesis

Build with the standard **Typst 0.15.1** CLI:

```sh
typst compile main.typ main.pdf
```

To export PDF/A-2b:

```sh
typst compile --pdf-standard a-2b main.typ main.pdf
```

The template is imported directly from the `template/` submodule. No installed
`@local/ensimag-nificent-thesis` package or modified Typst compiler is needed.
The first build downloads missing preview packages. Fira Code must be installed
for the code listings; Typst supplies New Computer Modern.

The template now uses Typst's [native multiple bibliographies](https://typst.app/docs/reference/model/bibliography/)
and [Glossy 0.9.2](https://typst.app/universe/package/glossy/).
`split-bibliography` partitions `works.yaml` into scientific literature and internet
sources, including articles whose parent is a website. It preserves the existing
`x-` citation keys by prefixing the serialized data once. Both sections use native
IEEE citations and share `group: "thesis"`; citation numbers are consecutive across
sections, replacing Alexandria's numbering interleaved across the two sections.
New Computer Modern's stylistic set 6 preserves the original calligraphic forms.

Compare pagination against the unchanged submission PDF with Python 3 and
Poppler (`pdftotext`):

```sh
python3 scripts/compare_pdf_layout.py main_submission.pdf main.pdf
```

The comparison checks page count, dimensions, blank pages, bibliography/glossary
start pages, and the page of every numbered figure, table, algorithm, and listing.
It also reports caption displacement in points; it does not claim pixel identity.
Use `--json report.json` to save the full comparison and `--pdftotext PATH` if
Poppler is outside `PATH`.

The migrated thesis has 75 pages, matching the submission. All 32 numbered
captions remain on their original pages. Minor equation and paragraph layout
changes remain with the newer typesetting engine.

## Defense presentation

Install Atkinson Hyperlegible Next and Lete Sans Math, then build the slide PDF
with Typst 0.15.1 and Touying 0.8.0:

```sh
typst compile presentation.typ presentation.pdf
```

The PDF includes each incremental reveal as a page, followed by the bonus slides.

# Politecnico di Torino cover variant

Build the separate version with Typst 0.15.1:

```sh
mkdir -p output/pdf
typst compile --pdf-standard a-2b main_polito.typ output/pdf/main_polito.pdf
```

`main.typ` remains the original Grenoble version. `main_polito.typ` uses the
same chapters, abstracts, acknowledgements, bibliography, and glossary, with
the cover renderer in `resources/polito-cover.typ`. The template accepts an
optional `cover-renderer` argument and retains its original cover by default.

The alternative entry point keeps the existing title, candidate, specialization,
supervisors, and September 2025 defense date. Its academic year is set to
2024/2025 in `main_polito.typ`; edit these cover details there as needed.
If thesis metadata or the chapter list changes, update both entry points.

The cover layout is inspired by Giacomo Bertelli's
[`polito-thesis` 0.1.3](https://typst.app/universe/package/polito-thesis) (MIT-0).
`resources/imgs/polito.png` was copied byte for byte from that package's
[`polito.png`](https://packages.typst.org/preview/polito-thesis-0.1.3.tar.gz).
The logo belongs to Politecnico di Torino; the package refers to the university's
[corporate image guidance](https://www.polito.it/ateneo/chi-siamo/immagine-coordinata-e-marchio).

The lower row uses the Grenoble INP and UGA SVG assets already in the template,
and the unmodified red Inria SVG from the
[official web logo pack](https://files.inria.fr/dircom/extranet/LOGOS_pack_web.zip)
linked by Inria's [visual identity charter](https://www.inria.fr/en/charter-use-visual-identity-inria).

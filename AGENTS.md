# Repository Guidelines

## Project Structure

This Quarto Book template produces HTML, Typst PDF, and DOCX versions of a thesis. Edit `index.qmd` and `chapters/*.qmd` for book content. Register new chapters and appendices in `_quarto.yml`, which also defines the output formats and post-render hook. Keep thesis metadata in `_metadata.yml`, bibliography entries in `references.bib`, and figure assets in `figures/`.

The bundled format extension lives in `_extensions/ytseis/quarto-thesis/`. Its `_extension.yml` defines format defaults and registers filters, templates, and resources. Edit `styles.css` for HTML styling and `typst/` for PDF layout. The extension’s `typst-show.typ` connects Quarto metadata to the PDF layout modules, and `numbering.typ` defines numbering rules. The `docx/` directory contains the Word templates and `layout.py`. The post-render hook in `_quarto.yml` runs `post-render.py`, which locates and runs `layout.py` in either supported extension layout. Use `chapters/how-to-use.qmd` for working examples of supported markup.

## Build and Preview

The README lists Quarto 1.11.9, Typst 0.15.1, and Python 3.12.3. Install the fonts configured in `_quarto.yml` when checking PDF typography.

- `quarto preview` starts a live HTML preview.
- `quarto render` builds all configured formats into `_book/`.
- `quarto render --to quarto-thesis-typst` builds the PDF. Substitute `quarto-thesis-html` or `quarto-thesis-docx` for an individual HTML or Word build.

The repository tracks the rendered sample in `_book/`. The GitHub Actions workflow publishes that directory to GitHub Pages when run manually on the default branch. Update sample outputs with Quarto when changing the published sample.

## Style and Naming

Follow nearby files. Use two-space indentation in YAML, Lua, and Typst blocks and four spaces in Python. Use lowercase, hyphenated chapter filenames and descriptive Quarto cross-reference IDs such as `fig-inside-cover-ja` and `tbl-cover-metadata`. Refer to figures from chapter files with paths such as `../figures/png.png`.

## Validation

Use rendered output to verify changes. Render all three formats when editing shared markup, metadata, or filters. Check the affected pages for working cross-references, citations, and layout. For DOCX changes, inspect the Word file after the Python post-render hook runs.

## Commits and Pull Requests

Use a concise commit subject that describes the change. Add `Co-authored-by: Codex <noreply@openai.com>` after a blank line for Codex-assisted commits. In pull requests, explain the change, list the formats you rendered, and include a screenshot or sample page for visual changes when helpful.

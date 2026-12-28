# Contributing to the templates

These are the Typst templates of [Freely Given Books](https://github.com/freely-given-books/books).
To fix a book or translate one you do not need to fork them: see that repository's
`CONTRIBUTING.md` and `TRANSLATING.md`. This page is for changes to the templates
themselves.

Everything here is under [CC0 1.0](LICENSE). By opening a pull request you say that the
work is yours to give and that you give it under CC0.

- `master` holds `@local/fgbooks`. The branches `fgbooks-commentary` and `fgbooksLBCF` hold
  the other two packages; open a pull request against the branch you mean to change.
- Each release is a tag, and each book names the version it uses, so a printed book never
  changes under a new release.
- To try a change, work on it in `typst/fgbooks-typst` of a books checkout. Give
  `typst.toml` the next version number and import that version in a book: `./fgb` builds
  an untagged version from the working copy.
- A book that uses none of what you add should come out as it did before. Build one with
  the last version and with yours, and compare the PDFs. Say in the pull request that you did.
- Add a line to `changelog.md`.

## Other languages

No language is written into the template. Its own words are settings with an English
default: `book(lang: .., region: .., labels: (..), font: ..)` and
`publisher-page(words: (..))`. If yours needs something they cannot do, add it as a
setting any language can use.

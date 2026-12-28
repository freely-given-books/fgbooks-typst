# fgbooks-commentary

The page of a Common Weal Press commentary on the Bible in print: 6×9, the notes numbered afresh on every page, the
verses of the page in the running head, a ruled head where a book of the Bible opens, the contents by chapter, and an
index of Scripture. Used by John Gill's *Exposition* (two columns, 8.5 pt) and Jerome on the Minor Prophets (one
column, 10 pt). For every other book: `fgbooks`.

```typst
#import "@local/fgbooks:0.15.0": publisher-page
#import "@local/fgbooks-commentary:0.1.0": *

#show: commentary.with(name: "Jerome on the Minor Prophets", author: "Jerome")
#title-page([Commentary], [ON THE MINOR PROPHETS], [Hosea to Micah], "I", [Jerome])
#page(publisher-page(note: [...]))
#contents()
#pagebreak(weak: true, to: "odd")

#sheet(1, "Jerome on Hosea", on: passage-on-page)[
  #opening("Hosea")
  #ruled([COMMENTARY ON], [HOSEA])
  #chapter(1, [CHAPTER 1])
  #sec("1.1") The comment, with a note.#footnote[Isa 29:11.#sr(22, 29, 11, 11, "29:11")]
]
#scripture-index()
```

| | |
| --- | --- |
| `commentary` | the volume: fonts, sizes, margins, notes. The defaults are Jerome's; Gill's file shows the other settings |
| `sheet(n, title)` | the pages of a book, in `n` columns; `on:` what the running head says of the page: `verses-on-page` (1:4–9, from `vs`) or `passage-on-page` (from `sec`) |
| `opening`, `ruled`, `chapter`, `middle`, `dropped` | heads, and an initial over three lines |
| `footnote`, `note-pages` | notes that say where they stand, for colophon's check that a note is on the page of its marker (`note_pages` in `volume.toml`) |
| `page-number`, `counted-number` | a page's number from its place in the file (default), or by Typst's counter where a preface has pages i, ii ... of its own |
| `one-width` (`commentary`) | the raised numbers of the notes take one width: without it a one-column volume with numbered notes may never settle |
| `foreign` | Hebrew, Arabic, Syriac |
| `title-page`, `contents` | the front; the publisher's page is `fgbooks`' own |
| `sr`, `scripture-index` | the index of the places the notes name |
| `fit` | a paragraph set a hair wider or closer |

A set keeps its own words and what only it has in a file of its own beside the volumes (`gill-print.typ`,
`jerome-print.typ`). This package is on the branch `fgbooks-commentary`; its versions are the tags
`fgbooks-commentary-X.Y.Z`. A change must leave the volumes of the version before as they are, or be a new setting.

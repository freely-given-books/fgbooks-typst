// fgbooks-commentary: the page of a Common Weal Press commentary on the Bible (John Gill's Exposition, Jerome on the
// Minor Prophets). 6x9; the notes numbered afresh on every page; the verses of the page in the running head; a ruled
// head where a book of the Bible opens. A set's own file (gill-print.typ, jerome-print.typ) gives the sizes and the
// words of its title page, and whatever only it has. README.md says how.
#import "@preview/droplet:0.3.1": dropcap

// ---- notes ----

// a note that says where it stands: colophon (note_faults) reads whether it is on the page of its marker
#let footnote(b) = { std.footnote({ [#metadata(none)<note-start>]; b; [#metadata(none)<note-end>] }); [#metadata(none)<note-mark>] }
// the page of each note's marker, and the pages the note begins and ends on; once, at the end of the volume
#let note-pages() = context { let at(l) = query(l).map(m => m.location().page()); [#metadata(at(<note-mark>).zip(at(<note-start>), at(<note-end>)))<note-pages>] }

// ---- the numbers of the pages ----

// the printed number of a page, from its place in the file, page 1 being where the first book opens. (Typst's own page
// counter can skip two at a blank page.)
#let page-number(loc) = loc.page() - query(<opening>).first().location().page() + 1
// the same by Typst's counter, for a volume whose preface has pages i, ii ... of its own
#let counted-number(loc) = counter(page).at(loc).first()

#let opens(label) = query(label).any(m => m.location().page() == here().page())
// the number at the foot of a page where something opens: it has no running head
#let opening-foot(label, size: 10pt, number: page-number, pattern: "1") = context if opens(label) { align(center, text(size: size, numbering(pattern, number(here())))) }
// a running head: the title in the middle, the page and what is on it outside
#let page-head(title, n, on: none, odd: true) = {
  if odd { grid(columns: (1fr, auto, 1fr), [], title, align(right, if on == none { n } else [#on #h(1.2em) #n])) } else { grid(columns: (1fr, auto, 1fr), if on == none { n } else [#n #h(1.2em) #on], title, []) }
}

// ---- the verses in the running head ----

// where the comment on a verse, or on verses a to b of chapter c, begins
#let vs(c, a, b) = [#metadata((c, a, b))<vs>]
// where the comment on a passage begins: "1.4" or "1.4-6"
#let sec(r) = [#metadata(r)<vs>]
#let verses-of-book() = query(selector(<vs>).after(query(selector(<opening>).before(here())).last().location()))

// every verse the page touches: 1:4–9 (vs)
#let verses-on-page() = {
  let pg = here().page()
  let mine = verses-of-book()
  let on = mine.filter(m => m.location().page() == pg)
  if mine.len() == 0 { return none }
  let pre = if on.len() > 0 { mine.at(mine.position(m => m.location() == on.first().location()) - 1, default: none) } else { mine.filter(m => m.location().page() < pg).at(-1, default: none) }
  if pre != none and pre.location().page() > pg { pre = none }
  let first = if pre != none { pre.value } else if on.len() > 0 { on.first().value }
  if on.len() > 0 { let p = on.first().location().position(); if p.y < 0.85in and p.x < 2in { first = on.first().value } }
  let last = if on.len() > 0 { on.last().value } else { first }
  if first != none { if first.at(0) == last.at(0) [#first.at(0):#first.at(1)#if last.at(2) != first.at(1) [–#last.at(2)]] else [#first.at(0):#first.at(1)–#last.at(0):#last.at(2)] }
}
// one passage a page (sec): on a left page the one it begins in, on a right page the last; before the first: the prologue
#let passage-on-page(odd, none-yet: [Prologue]) = {
  let pg = here().page()
  let mine = verses-of-book().filter(m => m.location().page() <= pg)
  let on = mine.filter(m => m.location().page() == pg)
  let before = mine.filter(m => m.location().page() < pg)
  let r = if on.len() > 0 and odd { on.last().value } else if before.len() > 0 { before.last().value } else if on.len() > 0 { on.first().value }
  if r != none { r.split("-").map(x => x.replace(".", ":")).join("–") } else { none-yet }
}

// ---- the page ----

// everything a volume is set in. fonts, size, leading: the text's; notes: (size, leading, gap, clearance); indent: a
// paragraph's; heading: the size of the chapters' heads; one-width: the raised numbers of the notes take one width
// whatever the number (one column, numbers: a number that took more room at 10 than at 9 moved the line, the page and
// with it the number, and the layout never settled); costs: Typst's costs for lone lines
#let commentary(name: "", author: none, fonts: ("Libertinus Serif",), size: 10pt, leading: 0.6em, indent: 1.2em, heading-size: 10pt,
  margin: (inside: 1.125in, outside: 0.6in, top: 0.8in, bottom: 0.65in), header-ascent: 0.14in, footer-descent: 0.02in, gutter: 0.2in,
  notes: (size: 8pt, leading: 0.45em, gap: 0.35em, clearance: 0.7em), note-numbering: "1", one-width: true, costs: (:), body) = {
  set document(title: name)
  set document(author: author) if author != none
  set page(width: 6in, height: 9in, margin: margin, header-ascent: header-ascent, footer-descent: footer-descent, header: none, footer: none)
  set columns(gutter: gutter)
  set text(font: fonts, size: size, lang: "en", hyphenate: true, number-type: "lining", costs: costs)
  set par(justify: true, leading: leading, first-line-indent: (amount: indent, all: true), spacing: leading)
  show heading: it => { set text(size: heading-size, weight: "regular"); it.body }
  set std.footnote(numbering: note-numbering)
  set std.footnote.entry(indent: 0pt, gap: notes.gap, clearance: notes.clearance, separator: line(length: 25%, stroke: 0.4pt))
  show std.footnote.entry: set text(size: notes.size)
  show std.footnote.entry: set par(leading: notes.leading, first-line-indent: 0pt)
  let number-of(loc) = counter(std.footnote).at(loc).first()
  show std.footnote: it => if not one-width { it } else { context { sym.wj; box(width: 0.42em, { let n = number-of(it.location())
    if n < 10 { super(str(n)) } else { scale(x: 66%, origin: left, box(super(str(n)))) } }); sym.wj } }
  show std.footnote.entry: it => if not one-width { it } else { set par(leading: notes.leading, first-line-indent: 0pt)
    box(width: 0.95em, super(str(number-of(it.note.location())))); it.note.body }
  body
  note-pages()
}

// the pages of a book of the Bible, in n columns: running head, and the notes begun afresh on every page
#let sheet(n, title, on: verses-on-page, size: 10pt, number-size: auto, number: page-number, b) = {
  set page(columns: n, header: { counter(std.footnote).update(0); context if not opens(<opening>) {
      set text(size: size)
      let p = number(here()); let odd = calc.odd(p)
      page-head(text(tracking: 0.08em, upper(title)), text(size: if number-size == auto { size } else { number-size }, str(p)), on: if on == passage-on-page { on(odd) } else { on() }, odd: odd) } },
    footer: opening-foot(<opening>, size: if number-size == auto { size } else { number-size }, number: number))
  b
}

// ---- heads ----

// the ruled head of a book: a line over the title (OVER, AN EXPOSITION), the title, a line under it (under)
#let ruled(over, title, under: none, size: 24pt, above: 0.22in, below: 0.32in) = {
  set par(first-line-indent: 0pt, justify: false)
  align(center, { v(0.3in); line(length: 100%, stroke: 1.2pt); v(2.2pt, weak: true); line(length: 100%, stroke: 0.4pt); v(above, weak: true)
    if over != none { text(size: 10.5pt, tracking: 0.18em, hyphenate: false, over); v(0.24in, weak: true) }
    text(size: size, hyphenate: false, title)
    if under != none { v(0.12in, weak: true); text(size: 11pt, style: "italic", under) }
    v(0.22in, weak: true); line(length: 1.1in, stroke: 0.4pt); v(below, weak: true) })
}
// where a book of the Bible opens: for the bookmarks, the contents and the running head
#let opening(name) = { [#metadata(none)<opening>]; place(hide(heading(level: 1, outlined: true, bookmarked: true, name))) }
// a head in the middle, never parted from what follows
#let middle(b, above: 1.9em, below: 1em) = block(above: above, below: below, width: 100%, sticky: true, breakable: false, align(center, { set par(first-line-indent: 0pt, justify: false); b }))
// a chapter; short: its name in the contents
#let chapter(n, title, short: auto, size: 11pt, tracking: 0.12em) = block(above: 1.9em, below: 1em, width: 100%, sticky: true, breakable: false, { set par(first-line-indent: 0pt); align(center, text(size: size, tracking: tracking, heading(level: 2, supplement: if short == auto { [#n] } else { short }, title))) })
// an initial over three lines
#let dropped(l, b) = { set par(first-line-indent: 0pt); dropcap(height: 3, gap: 3pt, hanging-indent: 0pt, overhang: 0pt, l + b) }

// Hebrew, Arabic and Syriac in the text; Arabic and Syriac hang far below the line: in the notes, set close, the line
// takes the room its letters need
#let deep(b) = context if text.size < 7.5pt { text(bottom-edge: "bounds", b) } else { b }
#let foreign(l, b) = if l == "ar" { deep(text(font: "Noto Naskh Arabic", size: 0.86em, lang: "ar", dir: rtl, style: "normal", b)) } else if l == "syr" { deep(text(font: ("Noto Sans Syriac", "Noto Serif Hebrew"), size: 0.86em, lang: "syr", dir: rtl, style: "normal", b)) } else if l == "he" { text(font: "Noto Serif Hebrew", size: 0.9em, lang: "he", dir: rtl, style: "normal", b) } else { text(style: "normal", b) }

// ---- the front ----

// the title page: over (AN), the title, what it is on, the volume; under: a line below the author
#let title-page(title, on, volume, number, author, over: none, under: none) = {
  set par(first-line-indent: 0pt, justify: false)
  page(align(center, { v(1.5in)
    if over != none { text(size: 13pt, tracking: 0.2em, over); v(0.12in) }
    text(size: 27pt, weight: "bold", tracking: 0.04em, title); v(0.12in)
    text(size: 13pt, tracking: 0.14em, on); v(0.3in); line(length: 1.65in, stroke: 0.6pt); v(0.3in)
    text(size: 17pt, style: "italic", volume); v(0.16in); text(size: 11pt, tracking: 0.14em)[VOLUME #number]; v(0.5in)
    text(size: 9pt)[◆]; v(0.35in); text(size: 14pt, smallcaps(author))
    if under != none { v(0.3in); text(size: 10.5pt, style: "italic", under) } }))
}

// the contents: each book, and its chapters in columns. above, below: around a book's line; row: between the chapters'
#let contents(number: page-number, pattern: h => "1", top: 0.35in, above: 2.3em, below: 1.15em, row: 0.95em, columns: (1fr,) * 4, column-gutter: 0.3in) = {
  set par(first-line-indent: 0pt, justify: false)
  page({ v(0.2in); align(center, text(size: 15pt, tracking: 0.08em)[Contents]); v(top)
    context { let hs = query(heading.where(level: 1)); let cs = query(heading.where(level: 2)); set text(size: 10pt)
      let dots = box(width: 1fr, repeat(gap: 0.25em)[.])
      for (i, h) in hs.enumerate() {
        let nx = if i + 1 < hs.len() { hs.at(i + 1).location().page() } else { 9999 }
        let mine = cs.filter(c => c.location().page() >= h.location().page() and c.location().page() < nx)
        block(above: above, below: below, sticky: true, link(h.location())[#text(size: 12.5pt, h.body) #dots #numbering(pattern(h), number(h.location()))])
        block(inset: (left: 0.6em), grid(columns: columns, column-gutter: column-gutter, row-gutter: row, ..mine.map(c => link(c.location())[#c.supplement #dots #str(number(c.location()))])))
      } } })
}

// ---- the index of Scripture ----

// a place in the Bible named in a note: the book's place in BIBLE, chapter, verse, last verse, and the place as printed
#let sr(b, c, v, w, p) = [#metadata((b, c, v, w, p))<sr>]
#let BIBLE = ("Genesis", "Exodus", "Leviticus", "Numbers", "Deuteronomy", "Joshua", "Judges", "Ruth", "1 Samuel", "2 Samuel", "1 Kings", "2 Kings", "1 Chronicles", "2 Chronicles", "Ezra", "Nehemiah", "Esther", "Job", "Psalms", "Proverbs", "Ecclesiastes", "Song of Songs", "Isaiah", "Jeremiah", "Lamentations", "Ezekiel", "Daniel", "Hosea", "Joel", "Amos", "Obadiah", "Jonah", "Micah", "Nahum", "Habakkuk", "Zephaniah", "Haggai", "Zechariah", "Malachi", "Matthew", "Mark", "Luke", "John", "Acts", "Romans", "1 Corinthians", "2 Corinthians", "Galatians", "Ephesians", "Philippians", "Colossians", "1 Thessalonians", "2 Thessalonians", "1 Timothy", "2 Timothy", "Titus", "Philemon", "Hebrews", "James", "1 Peter", "2 Peter", "1 John", "2 John", "3 John", "Jude", "Revelation", "Tobit", "Judith", "Wisdom", "Sirach", "Baruch", "1 Maccabees", "2 Maccabees")
// every place sr marks, with the pages, in three columns; note: a line or two under the title
#let scripture-index(note: none, size: 10pt, margin: (inside: 1.125in, outside: 0.55in), number: page-number) = {
  pagebreak(weak: true)
  set page(columns: 3, margin: margin, header: context if not opens(<index>) { set text(size: size); let p = number(here())
      page-head(text(tracking: 0.08em)[SCRIPTURE INDEX], str(p), odd: calc.odd(p)) },
    footer: opening-foot(<index>, size: size, number: number))
  set columns(gutter: 0.2in)
  place(top, float: true, scope: "parent", clearance: 1em, { [#metadata(none)<index>]; place(hide(heading(level: 1, bookmarked: true, [Scripture Index])))
    ruled(none, [Scripture Index])
    if note != none { align(center, text(size: 9pt, style: "italic", note)) } })
  set text(size: 8pt, hyphenate: false); set par(first-line-indent: 0pt, justify: false, leading: 0.41em, spacing: 0.41em)
  context {
    let seen = (:)
    for m in query(<sr>) {
      let (b, c, v, w, p) = m.value
      let k = str(b * 1000000000 + c * 1000000 + v * 1000 + calc.rem(w, 1000) + if w >= 1000 { 500 } else { 0 })
      let pg = number(m.location())
      let e = seen.at(k, default: (b, p, ()))
      if pg not in e.at(2) { e.at(2).push(pg) }
      seen.insert(k, e)
    }
    let last = none
    for k in seen.keys().sorted(key: int) {
      let (b, p, pgs) = seen.at(k)
      if b != last { block(above: 1.1em, below: 0.6em, sticky: true, text(size: 9pt, weight: "semibold", BIBLE.at(b))); last = b }
      block(above: 0.41em, below: 0.41em, par(hanging-indent: 1em)[#p#h(0.6em)#box(width: 1fr, repeat(gap: 0.3em, text(fill: luma(120))[.]))#h(0.4em)#pgs.map(str).join(", ")])
    }
  }
}

// a paragraph set a hair wider or closer, so that a note comes to the page of its marker
#let fit(t, b) = { set text(tracking: t); b }

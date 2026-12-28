// This function gets your whole document as its `body` and formats
// it as a simple book.
// A speech in dialogue (colophon's SPEECH_BLOCKS: #speech[#smallcaps[Christian]: ...]):
// its first line at the margin, the rest hung 2em, deeper than a paragraph's
// 12pt indent, so narrative after a speech does not read as more of it.
#let speech(body) = par(first-line-indent: 0pt, hanging-indent: 2em, body)

// A stanza of a section made of verse (STANZA_BLOCKS): not indented, ragged,
// set apart from the stanzas around it.
#let stanza(body) = block(above: 1.2em, below: 1.2em,
  par(first-line-indent: 0pt, justify: false, body))

// Two printed tables "laid even one against another" (colophon's
// table/@rend="parallel", Gouge's parallel of husbands' and wives' duties):
// #[ head lines, a numbered list, head lines, a numbered list ] <parallel>
// (book() shows the label with this, so a chapter file needs no import).
// Set as two columns: the heads side by side, kept with the first
// items, then item n against item n, a pair never split across pages.
// Anything else is set as it is.
// A genealogy printed as a tree (Perkins's Christian Oeconomie), a scope
// #[ ... ] <diagram> holding its lists, drawn as the 1609 page draws it: each
// name over its children, a brace over two or more, a short bar over one. A
// list with no nesting is a line of descent, one name under the other. Two
// trees side by side are parted by a rule. A name ending in a dash ("Abraham—")
// is joined by a line to the next name on its row (a brother; a husband in
// one tree, his wife in the other).
#let diagram(body) = context {
  let GAP = 1.4em.to-absolute()          // between brothers
  let DASH = 1.6em.to-absolute()         // more after a name joined to the next
  let TREE-GAP = 2.8em.to-absolute()     // between trees
  let ROW = measure[Ag].height           // a row of names
  let CONN = 1.1em.to-absolute()         // the space a brace or bar takes
  let PAD = 0.3em.to-absolute()          // between a name and a line
  let stroke = 0.5pt + text.fill

  let blank(k) = k == [ ] or k.func() == parbreak or k.func() == linebreak or (
    k.func() == text and k.text.trim() == "")
  let kids(c) = if c.has("children") { c.children } else { (c,) }
  let parse(it) = {
    let label = ()
    let children = ()
    for k in kids(it.body) {
      if k.func() == list.item { children.push(parse(k)) }
      else if not blank(k) or label.len() > 0 { label.push(k) }
    }
    while label.len() > 0 and blank(label.last()) { let _ = label.pop() }
    let dash = false
    if label.len() > 0 and label.last().func() == text and label.last().text.ends-with("—") {
      dash = true
      label.last() = text(label.last().text.trim("—", at: end).trim(at: end))
    }
    (label: label.join(), dash: dash, children: children)
  }
  let tops = kids(body).filter(k => k.func() == list.item).map(parse)
  if tops.len() == 0 { return body }
  // a line of descent: every name a child of the one before
  if tops.len() > 1 and tops.all(t => t.children.len() == 0) {
    let n = tops.last()
    for t in tops.slice(0, -1).rev() { n = (..t, children: (n,)) }
    tops = (n,)
  }

  let lw(n) = measure(n.label).width
  // the space after each child but the last: more after a dash, for its line
  let gaps(cs) = cs.slice(0, -1).map(c => if c.dash { GAP + DASH } else { GAP })
  let width(n) = {
    let span = if n.children.len() == 0 { 0pt } else {
      n.children.map(width).sum() + gaps(n.children).sum(default: 0pt) }
    calc.max(lw(n), span)
  }
  let depth(n) = 1 + n.children.map(depth).fold(0, calc.max)
  let line-at(x0, y0, x1, y1) = place(top + left,
    line(start: (x0, y0), end: (x1, y1), stroke: stroke))

  // a subtree from x (its left) at row d: what to draw, and every name's place
  let lay(n, x, d) = {
    let W = width(n)
    let cx = x + W / 2
    let y = d * (ROW + CONN)
    let out = (place(top + left, dx: cx - lw(n) / 2, dy: y, n.label),)
    let names = ((d: d, cx: cx, w: lw(n), dash: n.dash, y: y),)
    if n.children.len() > 0 {
      let span = n.children.map(width).sum() + gaps(n.children).sum(default: 0pt)
      let cx0 = x + (W - span) / 2
      let edges = ()
      let after = gaps(n.children) + (0pt,)
      for (i, c) in n.children.enumerate() {
        let r = lay(c, cx0, d + 1)
        out += r.out
        names += r.names
        edges.push((cx0 + width(c) / 2 - lw(c) / 2, cx0 + width(c) / 2 + lw(c) / 2))
        cx0 += width(c) + after.at(i)
      }
      let top-y = y + ROW + PAD
      let bot-y = y + ROW + CONN - PAD
      if n.children.len() == 1 {
        out.push(line-at(cx, top-y, cx, bot-y))
      } else {
        // a brace: a rule over the children, its ends turned down, a peak
        // under the parent
        let (l, r) = (edges.first().at(0), edges.last().at(1))
        let mid = (top-y + bot-y) / 2
        let peak = 0.22em.to-absolute()
        out += (line-at(l, mid, cx - peak, mid), line-at(cx + peak, mid, r, mid),
                line-at(cx - peak, mid, cx, top-y), line-at(cx, top-y, cx + peak, mid),
                line-at(l, mid, l, bot-y), line-at(r, mid, r, bot-y))
      }
    }
    (out: out, names: names)
  }

  let out = ()
  let names = ()
  let x = 0pt
  let rules = ()
  for (i, t) in tops.enumerate() {
    if i > 0 { rules.push(x - TREE-GAP / 2) }
    let r = lay(t, x, 0)
    out += r.out
    names += r.names
    x += width(t) + TREE-GAP
  }
  let W = x - TREE-GAP
  let rows = tops.map(depth).fold(0, calc.max)
  let H = rows * ROW + (rows - 1) * CONN
  for rx in rules { out.push(line-at(rx, 0pt, rx, H)) }
  // a name ending in a dash: a line to the next name on its row
  for a in names.filter(n => n.dash) {
    let b = names.filter(n => n.d == a.d and n.cx > a.cx).sorted(key: n => n.cx)
    if b.len() > 0 {
      let b = b.first()
      let y = a.y + ROW / 2
      out.push(line-at(a.cx + a.w / 2 + PAD, y, b.cx - b.w / 2 - PAD, y))
    }
  }
  block(width: 100%, breakable: false, above: 1.1em, below: 1.1em,
    align(center, box(width: W, height: H, out.join())))
}

#let parallel(body) = {
  let blank(k) = k == [ ] or (k.func() == text and k.text.trim() == "")
  let halves = ((heads: (), items: ()),)
  let cur = ()
  let in-items = false
  for k in (if body.has("children") { body.children } else { (body,) }) {
    if k.func() == enum.item {
      if cur.len() > 0 { halves.last().heads.push(cur.join()); cur = () }
      halves.last().items.push(k.body)
      in-items = true
    } else if k.func() == parbreak {
      if cur.len() > 0 { halves.last().heads.push(cur.join()); cur = () }
    } else if not blank(k) or cur.len() > 0 {
      if in-items {
        halves.push((heads: (), items: ()))
        in-items = false
      }
      cur.push(k)
    }
  }
  if cur.len() > 0 { halves.last().heads.push(cur.join()) }
  if halves.len() != 2 { return body }
  let (a, b) = halves
  let cols = (columns: (1fr, 1fr), column-gutter: 1.2em)
  let item(xs, i) = if i < xs.len() {
    par(hanging-indent: 1.4em, box(width: 1.4em)[#(i + 1).] + xs.at(i))
  }
  set par(justify: false, first-line-indent: 0em)
  set text(size: 0.9em)
  block(above: 1.4em, below: 0.9em, sticky: true, grid(..cols,
    ..(a, b).map(h => align(center, stack(spacing: 0.65em, ..h.heads)))))
  block(below: 1.4em, grid(..cols, row-gutter: 0.75em,
    ..range(calc.max(a.items.len(), b.items.len()))
      .map(i => (item(a.items, i), item(b.items, i))
        .map(c => grid.cell(breakable: false, c))).flatten()))
}

// Common Weal Press: the press's seal and device, and its publisher's page.
// The artwork is in press/: the seal is a fountain cut in woodcut from a
// roundel (traced to vector, so it holds at a quarter of an inch on a
// spine); the device is the same fountain in its town square, the ribbons
// lettered "Drink freely" and "Let the one who is thirsty come" (Revelation
// 22:17) in Cinzel, set as outlines so it needs no font. Every colour can be
// given, so a cover sets the seal in its own.
#let _recolour(file, dark, light) = bytes(read(file)
  .replace("#000", "@DARK@").replace("#fff", light.to-hex())
  .replace("@DARK@", dark.to-hex()))

// The seal: a solid roundel with the fountain in the paper's colour.
#let press-seal(width: 0.6in, roundel: black, fountain: white) = image(
  _recolour("press/seal.svg", roundel, fountain), format: "svg", width: width)

// The seal with the fountain cut through, so the ground shows in it: for a
// cover, set in the cover's light colour on its dark ground.
#let press-seal-knockout(width: 0.6in, fill: white) = image(
  _recolour("press/seal-knockout.svg", fill, white), format: "svg", width: width)

// The seal as a positive: a dark fountain on the page, inside a ring.
#let press-seal-positive(width: 0.6in, ink: black, paper: white) = image(
  _recolour("press/seal-positive.svg", ink, paper), format: "svg", width: width)

// The device, black, for the publisher's page and title pages.
#let press-device(width: 2.4in) = image("press/device.svg", width: width)

// The publisher's page's words. An edition in another language gives its own,
// all or some of them: publisher-page(words: (motto: [...], ...)). The press's
// name, its addresses and the device stay as they are.
#let publisher-words = (
  motto: [Christian classics, freely given.],
  licence: [This edition is published by Common Weal Press and dedicated to the
    public domain under the Creative Commons CC0 1.0 Universal Public Domain
    Dedication. You are free to copy, distribute, modify and use it for any
    purpose, without asking.],
  verse: [_Freely you have received; freely give._ — Matthew 10:8],
  printing: [Printed copies are sold at the cost of printing: no revenue or royalty
    is made from them.],
  downloads: [Free ebooks, PDFs and at-cost printed copies:],
  contact: [Corrections and questions:],
)

// The words of `given` over the English ones; a name that is not one of them
// is a slip, and says so.
#let _words(english, given, what) = {
  if given == () { return english }        // "()" with nothing in it is an array to Typst
  for k in given.keys() {
    assert(k in english, message: what + ": no \"" + k + "\" (" + english.keys().join(", ") + ")")
  }
  english + given
}

// The publisher's page, the verso of the title page: pass it to book() as
// `publishing-info`. `note` is the book's own lines (where its text comes
// from, say), set under the licence; `isbn` once the book has one; `words`
// the page's words in another language (publisher-words); `font` as book()'s,
// for a script Libertinus Serif does not have.
#let publisher-page(note: none, isbn: none, height: 6.9in, words: (:), font: "Libertinus Serif") = block(height: height, width: 100%, {
  let w = _words(publisher-words, words, "publisher-page words")
  set align(center)
  // the press's page is the same in every book, whatever the book is set in
  set text(font: font, size: 9pt)
  set par(justify: false, leading: 0.6em, spacing: 0.9em, first-line-indent: 0pt)
  let rule = line(length: 0.6in, stroke: 0.5pt)
  let head = {
    v(0.5em)
    text(19pt)[Common Weal Press]
    v(-0.35em)
    text(10.5pt, style: "italic", w.motto)
    v(0.1em)
    rule
  }
  let middle = {
    [#w.licence
    // the address kept whole, on a line of its own if need be
    #box(link("https://creativecommons.org/publicdomain/zero/1.0/")[creativecommons.org/publicdomain/zero/1.0])]
    parbreak()
    image("press/public-domain.png", width: 42%)
    parbreak()
    w.verse
    parbreak()
    w.printing
    if note != none { parbreak(); note }
    if isbn != none { parbreak(); [ISBN #isbn] }
  }
  let foot = {
    rule
    v(-0.2em)
    w.downloads
    v(-0.45em)
    text(10pt, tracking: 0.05em)[commonwealpress.org]
    v(-0.3em)
    text(7.5pt)[#w.contact #link("mailto:books@commonwealpress.org")[books\@commonwealpress.org]]
  }
  layout(size => {
    // the device (square) takes what the words leave, at most 2.4in: a book
    // with a long note (a volume of a set, where its text comes from) gets
    // a smaller device rather than a page that overflows
    let words = (head, middle, foot).map(b => measure(block(width: size.width, b)).height).sum()
    let device = calc.max(1.4in, calc.min(2.4in, height - words - 0.45in))
    press-device(width: device)
    head
    v(1fr)
    middle
    v(1fr)
    foot
  })
})

// Content without its footnotes (a heading's words for its PDF bookmark).
#let strip-notes(c) = {
  if type(c) != content { return c }
  if c.func() == footnote { return [] }
  if c.has("children") { return c.children.map(strip-notes).join() }
  if c.func() == emph { return emph(strip-notes(c.body)) }
  if c.func() == strong { return strong(strip-notes(c.body)) }
  c
}

// A heading's hidden copy without its notes, carrying its PDF bookmark.
#let bookmark-copy(it) = place(hide[#heading(level: it.level, outlined: false,
  bookmarked: true, strip-notes(it.body)) <bookmark-only>])

// The <kicker> of the chapter whose heading is at loc: the one set after
// the chapter before it (a chapter without one, a dedication, has none)
#let kicker-at(loc) = {
  let sel = selector(<kicker>).before(loc)
  let prev = query(selector(heading.where(level: 2)).before(loc, inclusive: false))
  if prev.len() > 0 { sel = sel.after(prev.last().location()) }
  let ks = query(sel)
  if ks.len() > 0 { ks.last().value }
}

// The words the template sets itself. An edition in another language gives its
// own: book(labels: (contents: [...], ...)). `part` is a function of the part's
// number, so the language can set the number where it belongs, and in the
// capitals it wants (Typst's upper() knows only the English ones).
#let book-labels = (
  contents: [Chapters],
  foreword: [Foreword],
  part: number => upper[Part #number],
)

#let book(
  // The book's title.
  title: [Book title],
  subtitle: none,

  // The book's author.
  author: none,

  // A dedication to display on the third page.
  dedication: none,

  // Details about the book's publisher that are
  // display on the second page.
  publishing-info: none,

  // Foreword (typically by someone other than the author)
  foreword: none,

  // Preface by author
  preface: none,

  // Page dimensions
  page-width: 5.5in,
  page-height: 8.5in,
  // The running head sits in the top margin, header-ascent above the text,
  // so the top margin is the deeper one: with these, the head is 0.5in from
  // the trim (Lulu's safety margin) and nothing prints in the bottom margin.
  // The inside margin should follow Lulu's table for the page count (0.625in
  // for 61-150 pages, 1in for 151-400, 1.125in for 401-600); ./fgb build
  // checks it.
  page-margin: (bottom: 0.6in, top: 0.9in, outside: 0.75in, inside: 0.875in),
  header-ascent: 0.15in,

  // The body text size; the title page, contents and anything else sized in
  // em follow it. 11pt from 0.7.0 (12pt before).
  font-size: 11pt,

  // Make outline optional - good for small books with no chapters  
  show-outline: true,

  // The language of the text (ISO 639, "en"; region as "GB", if it matters):
  // its hyphenation, its quotation marks, the letters of its small capitals and
  // the direction it is read in.
  lang: "en",
  region: none,

  // The template's own words in that language (book-labels).
  labels: (:),

  // The text's typeface: another only for a script Libertinus Serif does not have
  // (it has Latin, Greek, Cyrillic and Hebrew).
  font: "Libertinus Serif",

  // The book's content.
  body,
) = {
  let words = _words(book-labels, labels, "book labels")

  // Creates a pagebreak to the given parity where empty pages
  // can be detected via `is-page-empty`.
  let detectable-pagebreak(to: "odd") = {
    [#metadata(none) <empty-page-start>]
    pagebreak(to: to)
    [#metadata(none) <empty-page-end>]
  }

  // Workaround for https://github.com/typst/typst/issues/2722
  let is-page-empty() = {
    let page-num = here().page()
    query(<empty-page-start>)
      .zip(query(<empty-page-end>))
      .any(((start, end)) => {
        (start.location().page() < page-num
          and page-num < end.location().page())
      })
  }

  // Set the document's metadata.
  set document(title: title, author: if author != none { author } else { () })

  // Libertinus Serif: real small capitals (smcp), and every Greek and pointed
  // Hebrew character the books use. Liberation Serif (to 0.5.5) had no small
  // capitals, so smallcaps() printed plain lower case.
  set text(font: font, size: font-size, lang: lang, region: region)

  // Configure the page properties.
  set page(
    width: page-width,
    height: page-height,
    margin: page-margin,
  )

  // The first page - title page with elegant styling
  page(align(center + horizon, {
    // Decorative top ornament
    text(1.2em, tracking: 0.5em, [~ ~ ~])
    v(2em)

    // Title in prominent smallcaps
    text(26pt, weight: 700, tracking: 0.1em, smallcaps(title))

    // Decorative line under title
    v(1.5em)
    line(length: 40%, stroke: 0.75pt)
    v(1.5em)

    // Subtitle in italics
    if subtitle != none {
      text(1.1em, style: "italic", subtitle)
      v(2em)
    }

    // Decorative flourish before author
    text(0.9em, tracking: 0.3em, sym.diamond.filled)
    v(1.5em)

    // Author in elegant smallcaps
    if author != none {
      text(1.3em, tracking: 0.15em, smallcaps(author))
    }

    // Bottom decorative element
    v(3em)
    text(1.2em, tracking: 0.5em, [~ ~ ~])
  }))

  // Display publisher info at the bottom of the second page.
  if publishing-info != none {
    align(center + bottom, text(0.8em, publishing-info))
  }

  pagebreak()

  // Display the dedication at the top of the third page.
  if dedication != none {
    v(15%)
    align(center, strong(dedication))
    pagebreak(to: "odd")
  }

  // Display the foreword with proper formatting
  if foreword != none {
    pagebreak(to: "odd", weak: true)
    v(5%)
    align(center, text(22pt, weight: 700, words.foreword))
    v(2.5em)
    set par(spacing: 0.78em, leading: 0.78em, first-line-indent: 0pt, justify: true)
    foreword
  }

  if preface != none {
    pagebreak(to: "odd", weak: true)
    preface
  }

  // Ensure body starts on odd page
  pagebreak(to: "odd", weak: true)

  // Configure paragraph properties.
  set par(spacing: 0.78em, leading: 0.78em, first-line-indent: 12pt, justify: true)

  // A paragraph after a list keeps its first-line indent: Typst indents only
  // a paragraph that follows a paragraph, so a list ends with an empty one,
  // set back by the paragraph spacing so nothing moves.
  let end-with-par(it) = { it; v(-0.78em); par(first-line-indent: 0pt, box(height: 0pt)) }
  show enum: end-with-par
  show list: end-with-par
  // and so does one after a block set off (#block(inset: (x: 1em))[...]:
  // Gouge's propositions, Owen's arguments)
  show block.where(inset: (left: 1em, right: 1em)): end-with-par

  // Every list starts at a paragraph's first-line indent, so its numbers
  // never stand left of the paragraphs around it; one that belongs to a
  // numbered point sets its own indent further in (colophon's indent: 24pt).
  set enum(indent: 12pt)
  set list(indent: 12pt)
  // and has half a line's space above and below it, so a paragraph after it,
  // its first line at the same indent, does not read as its next item
  show enum: set block(above: 1.28em, below: 1.28em)
  show list: set block(above: 1.28em, below: 1.28em)

  // A list inside a list item is set one step further in (Gouge's "4. Good
  // will" and its four points, a brace in 1622): at the item's text it lines
  // up with a paragraph's first-line indent, and its 1. 2. 3. read on into
  // the numbered paragraphs after it.
  let nested-in(it) = {
    show enum: set enum(indent: 1.2em)
    show list: set list(indent: 1.2em)
    show enum: set block(above: 0.78em, below: 0.78em)
    show list: set block(above: 0.78em, below: 0.78em)
    it
  }
  show enum: nested-in
  show list: nested-in

  // Two printed tables set against each other: #[ ... ] <parallel>
  show <parallel>: parallel

  // A genealogy printed as a tree: #[ ... ] <diagram>
  show <diagram>: diagram

  // An em dash set straight after a word stays with it ("phrases,—" never
  // leaves the dash alone on the next line); a spaced dash may still break.
  show regex("\S—"): it => {
    let s = it.text
    s.slice(0, s.len() - "—".len()) + "\u{2060}—"
  }

  // Footnote markers that touch ("titles223224") are kept apart by a
  // superscript comma (223,224): an invisible mark after each marker, and a
  // marker set straight after the previous one's mark (or one space on)
  // gets the comma.
  // A note's own mark (Gouge's *) is set larger than a number, in the text
  // and at the foot, so it is found at a glance
  show footnote.entry: it => if type(it.note.numbering) == function {
    show "*": set text(1.6em, baseline: 0.35em, top-edge: 0pt, bottom-edge: 0pt)
    it
  } else { it }
  show footnote: it => {
    // (its lines keep their height: the larger mark takes no room)
    show "*": s => if type(it.numbering) == function {
      text(1.6em, baseline: 0.35em, top-edge: 0pt, bottom-edge: 0pt, s)
    } else { s }
    // A marker stays on the line of the words it follows: the space before
    // it goes, and a word joiner keeps a line from breaking there (after
    // "hand?" or "commonwealth?" a marker could start the next line)
    h(0pt, weak: true)
    "\u{2060}"
    context {
      let prev = query(selector(<fn-end>).before(here(), inclusive: false))
      if prev.len() > 0 {
        let p = prev.last().location().position()
        let q = here().position()
        // straight after it, or after the space between them (pulled back)
        if (p.page == q.page and calc.abs(p.y - q.y) < 1pt and
            q.x >= p.x - 0.5pt and q.x - p.x < 0.6em.to-absolute()) {
          h(p.x - q.x) + super[,]
        }
      }
    }
    it
    [#metadata(none)<fn-end>]
    // a note set with its printed mark (#footnote(numbering: (..) => "*")[..],
    // Gouge's * references) is not counted: the numbers go on past it
    if type(it.numbering) == function { counter(footnote).update(n => n - 1) }
  }

  // Start with a chapter outline.
  // Use short titles in the outline if available
  if show-outline {
    show outline.entry.where(level: 1): it => {
      let loc = it.element.location()
      v(1em)
      text(1.1em, weight: 600, smallcaps(link(loc, it.element.body)))
      h(1fr)
      text(1.1em, weight: 600, link(loc, str(loc.page())))
      linebreak()
    }
    show outline.entry.where(level: 2): it => {
      let loc = it.element.location()
      let all-short = query(<short>)
      let all-h2 = query(heading.where(level: 2))
      let has-h1 = query(heading.where(level: 1)).len() > 0

      // Find this heading's index in the list of all level 2 headings
      let idx = all-h2.position(h => h.location() == loc)

      // Get the corresponding short title by index
      let title = if idx != none and idx < all-short.len() {
        all-short.at(idx).value
      } else {
        it.element.body
      }

      // Indent if level 1 headings exist
      let indent = if has-h1 { 1.5em } else { 0em }

      // chapters with a <kicker> are listed under its part (a treatise),
      // each with its sections
      let k = kicker-at(loc)
      let prev = if idx != none and idx > 0 { kicker-at(all-h2.at(idx - 1).location()) }
      let part = if type(k) == dictionary { k.at("part", default: none) }
      if part != none and (type(prev) != dictionary or prev.at("part", default: none) != part) {
        v(0.8em, weak: true)
        text(tracking: 0.04em, smallcaps(part))
        linebreak()
      }
      let secs = if type(k) == dictionary { k.at("sections", default: none) }
      if secs == none {
        pad(left: indent, link(loc)[
          #title
          #box(width: 1fr, it.fill)
          #loc.page()
          #linebreak()
        ])
      } else {
        // the sections in a column of their own before the page
        // on a title's last line, where its leaders end
        pad(left: indent + 1em, link(loc, grid(columns: (1fr, 4.6em, 1.8em),
          align: (left, right + bottom, right + bottom),
          [#title #box(width: 1fr, it.fill)],
          text(0.9em, style: "italic", secs),
          str(loc.page()))))
      }
    }
    outline(title: words.contents, depth: 2)
  }
  pagebreak(to: "odd", weak: true)

  set quote(block: true)
  // Typst's own spacing round a block quote is uneven (about 6.6pt more
  // above than below: All of Grace, p. 16, "even dared to say:"); the same
  // space either side, what it gave below.
  show quote.where(block: true): set block(spacing: 1.8em)

  // Configure page properties.
  set page(
    width: page-width,
    height: page-height,
    margin: page-margin,
    header-ascent: header-ascent,
    // The header always contains the book chapter title on odd pages and
    // the book title on even pages, unless
    // - we are on an empty page
    // - we are on a page that starts a chapter
    header: context {
      // Is this an empty page inserted to keep page parity?
      if is-page-empty() {
        return
      }

      // Are we on a page that starts a part or chapter?
      let i = here().page()
      if query(heading.where(level: 1)).any(it => it.location().page() == i) {
        return
      }
      if query(heading.where(level: 2)).any(it => it.location().page() == i) {
        return
      }

      // Get the short chapter title from metadata
      let short-title = {
        let meta-query = query(selector(metadata).before(here()))
          .filter(it => it.value != none and it.label == <short>)
        if meta-query.len() > 0 {
          meta-query.last().value
        } else {
          // Fallback to chapter heading if no metadata found
          let before = query(selector(heading.where(level: 2)).before(here()))
          if before != () {
            before.last().body
          }
        }
      }

      if short-title != none {
        set text(0.9em)
        let chapter-header = smallcaps(short-title)
        // a chapter with a <kicker> part (Gouge's treatise) has it on the
        // left-hand page, so it can be found from any page
        let ch = query(selector(heading.where(level: 2)).before(here()))
        let kick = if ch.len() > 0 { kicker-at(ch.last().location()) }
        let part = if type(kick) == dictionary { kick.at("part", default: none) }
        let book-title = smallcaps(if part != none { part } else { title })
        set heading(numbering: "1.1")
        show heading.where(level: 1): it => pagebreak(weak: true) + it
        // A running head is one line: a title too long for it (small
        // capitals are wide) is set smaller, down to 70%, rather than
        // wrapping up into the top margin.
        let fit(body, width) = {
          let w = measure(body).width
          if w <= width { body } else { text(size: calc.max(width / w, 0.7) * 1em, body) }
        }
        layout(size => grid(
          columns: (1fr, 10fr, 1fr),
          align: (left, center, right),
          row-gutter: 0pt,
          if calc.even(i) [#i],
          fit(if calc.even(i) { book-title } else { chapter-header }, size.width * 10 / 12),
          if calc.odd(i) [#i],
        ))
        v(-0.4em)
        line(length: 100%, stroke: 0.5pt)
      }
    },
  )

  // Configure part/section headings (level 1).
  show heading.where(level: 1): it => {
    // Always start on odd pages (recto).
    detectable-pagebreak(to: "odd")

    // Create the heading numbering
    let number = if it.numbering != none {
      counter(heading).display(it.numbering)
    }

    // Part page with decorative styling
    page(header: none, {
      v(1fr)
      align(center, {
        if number != none {
          text(14pt, tracking: 0.2em, (words.part)(number))
          v(1.5em)
        }
        line(length: 30%, stroke: 0.75pt)
        v(1em)
        text(28pt, weight: 700, smallcaps(it.body))
        v(1em)
        line(length: 30%, stroke: 0.75pt)
      })
      v(1fr)
      // Mark for detecting blank verso after part page
      [#metadata(none) <empty-page-start>]
    })
    pagebreak(to: "odd", weak: true)
    [#metadata(none) <empty-page-end>]
  }

  // Configure chapter headings.
  show heading.where(level: 2): it => {
    // Always start on odd pages.
    detectable-pagebreak(to: "odd")

    // Create the heading numbering.
    let number = if it.numbering != none {
      counter(heading).display(it.numbering)
      h(7pt, weak: true)
    }

    // A chapter's place in the work's own divisions, from its
    // #metadata((part: [..], sections: [..])) <kicker> (set before the
    // chapter it belongs to; a chapter may have none), set in the space above
    // the title so the chapter's text does not move. Gouge's chapters are
    // the edition's; his treatises and numbered sections are what his
    // references name ("Treat. 4. §. 2.")
    set par(justify: false)
    context {
      let k = kicker-at(it.location())
      let line = if type(k) == dictionary {
        let bits = ()
        if k.at("part", default: none) != none { bits.push(smallcaps(k.part)) }
        if k.at("sections", default: none) != none { bits.push(emph(k.sections)) }
        if bits.len() > 0 { align(center, text(10pt, tracking: 0.03em, bits.join([ · ]))) }
      }
      v(5%)
      align(center, {
        // placed over the title, taking no room of its own
        if line != none { place(top + center, dy: -(measure(line).height + 1.2em), line) }
        text(22pt, weight: 700, hyphenate: false, [#number#it.body])
      })
    }
    v(2.5em)
  }

  // Configure level 3 headings.
  show heading.where(level: 3): it => {
    if it.at("label", default: none) == <bookmark-only> { return none }
    let number = if it.numbering != none {
      counter(heading).display(it.numbering)
      h(7pt, weak: true)
    }

    v(1em)
    // sticky: kept on the page of the text after it, never left at the foot
    // of a page; spaced as the paragraph it used to be
    block(sticky: true, above: 0.78em, below: 0.78em, {
      bookmark-copy(it)
      text(1.2em, weight: 600, [#number #it.body])
    })
    v(0.75em)
  }

  // Configure level 4 headings.
  show heading.where(level: 4): it => {
    if it.at("label", default: none) == <bookmark-only> { return none }
    let number = if it.numbering != none {
      counter(heading).display(it.numbering)
      h(7pt, weak: true)
    }

    v(0.75em)
    block(sticky: true, above: 0.78em, below: 0.78em, {
      bookmark-copy(it)
      text(11pt, weight: 700, [#number #it.body])
    })
    v(0.4em)
  }

  show heading: set text(11pt, weight: 400)

  // A section heading's PDF bookmark is its words without its notes (Typst
  // would run a note's text on after the heading's, Gouge vol. III p. 117):
  // its own bookmark is off, and a hidden copy without the notes, labelled
  // <bookmark-only> and set inside the heading's block (so on its page),
  // carries it. Show rules of a book's own leave the copy be.
  show heading.where(level: 3): set heading(bookmarked: false)
  show heading.where(level: 4): set heading(bookmarked: false)


  // Aligned text is not justified or hyphenated: a centered paragraph is
  // centered line by line, a signature set right is ragged on the left.
  // (A `.where(alignment: ...)` selector does not match here: 0.5.4's rule
  // for centered text never took effect.)
  show align: set par(justify: false)
  show align: set text(hyphenate: false)

  body
}

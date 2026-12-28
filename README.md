# fgbooks-typst

The Typst templates for the print editions of
[Freely Given Books](https://github.com/freely-given-books/books), used there as
`@local/fgbooks`.

```typ
#import "@local/fgbooks:0.16.0": *

#show: book.with(
  title: [Book Title],
  author: "Book Author",
  publishing-info: publisher-page(),
)

== Chapter I
```

For a book in another language, give `book` its `lang`, and its own words for what the
template sets (`book-labels`), and `publisher-page` its `words` (`publisher-words`):

```typ
#show: book.with(
  title: [..],
  author: "..",
  lang: "xx",
  labels: (contents: [..], foreword: [..], part: number => [.. #number]),
  publishing-info: publisher-page(words: (motto: [..], licence: [..])),
)
```

`lib.typ` explains every setting; `changelog.md` says what changed. To propose a change, see
[CONTRIBUTING.md](CONTRIBUTING.md). CC0 1.0.

#let _leading = 3pt
#let _tight = 2pt
#let _indent = 8.5pt
#let _gutter = 18pt
#let _front-inset = 79pt
#let _thin = 0.5pt
#let _thick = 3pt

#let tablenote(body) = block(above: 5pt, width: 100%, {
  set align(left)
  set text(7pt)
  set par(justify: true, first-line-indent: 0pt)
  body
})

#let _surname(name) = name.split(" ").last()

#let _running-authors(authors) = {
  let names = authors.map(a => _surname(a.name))
  if names.len() == 0 { none }
  else if names.len() == 1 { names.first() }
  else if names.len() == 2 { names.join(" and ") }
  else [#names.first() _et al._]
}

#let _as-array(x) = if type(x) == array { x } else if x == none { () } else { (x,) }

#let _author-line(authors) = {
  let marks(a) = {
    let m = _as-array(a.at("affiliation", default: none)).map(str)
    if a.at("corresponding", default: false) { m.push("*") }
    if m.len() > 0 { super(m.join(",")) }
  }
  let rendered = authors.map(a => [#a.name#marks(a)])
  if rendered.len() < 2 { rendered.join() }
  else { rendered.slice(0, -1).join(", ") + [ and ] + rendered.last() }
}

#let _affiliation-line(affiliations) = {
  let items = ()
  for (i, a) in affiliations.enumerate(start: 1) { items.push[#super(str(i))#a] }
  items.join([, ])
}

#let bioinformatics(
  title: none,
  short-title: none,
  subject: [Subject Section],
  category: [Manuscript Category],
  authors: (),
  affiliations: (),
  running-authors: auto,
  editor: none,
  history: none,
  abstract: none,
  keywords: (),
  journal: [Bioinformatics],
  year: [YYYY],
  doi: "10.1093/bioinformatics/xxxxx",
  publication-date: [DD Month YYYY],
  copyright: none,
  first-page: 1,
  line-numbers: false,
  readable: true,   // true = slightly airier spacing, same layout
  serif: "TeX Gyre Termes",
  sans: "TeX Gyre Heros",
  body,
) = {
  let running-authors = if running-authors == auto {
    _running-authors(authors)
  } else { running-authors }
  let short-title = if short-title == none { context document.title } else { short-title }

  // Readability spacing (only these values change; layout stays the same)
  let leading = if readable { 4.2pt } else { _leading }
  let par-spacing = if readable { leading + 1.5pt } else { _leading }
  let fig-gap = if readable { 8pt } else { 6pt }
  let table-y = if readable { 4pt } else { 3pt }

  set document(title: title) if title != none
  set document(author: authors.map(a => a.name), keywords: keywords)

  set page(
    paper: "us-letter",
    margin: (top: 63.35pt, bottom: 63.35pt, inside: 54.7pt, outside: 69.1pt),
    columns: 2,
    header-ascent: 11.75pt,
    header: context {
      let p = here().page()
      if p > 1 {
        let num = text(9pt, style: "normal", counter(page).display())
        set text(font: sans, size: 8pt, weight: "bold", style: "italic")
        if calc.even(p) [#num #h(1em) #running-authors]
        else { align(right)[#short-title #h(1em) #num] }
        v(4pt, weak: false)
        line(length: 100%, stroke: _thin)
      }
    },
    footer: context {
      if here().page() == 1 and copyright != none {
        set text(font: sans, size: 7pt)
        set par(justify: false, leading: 3pt)
        copyright
      }
    },
  )
  set columns(gutter: _gutter)
  counter(page).update(first-page)

  set text(
    font: serif, size: 8pt, lang: "en",
    top-edge: 0.8em, bottom-edge: -0.2em,
  )
  set par(
    justify: true,
    leading: leading,
    spacing: par-spacing,
    first-line-indent: _indent,
  )
  set par.line(numbering: "1", numbering-scope: "page") if line-numbers
  show par.line: set text(6pt) if line-numbers

  set heading(numbering: (..n) => if n.pos().len() < 4 { numbering("1.1.1", ..n) })
  show heading: set par(first-line-indent: 0pt, justify: false)

  let numbered(it, slot) = if it.numbering == none { it.body } else {
    grid(columns: (slot, 1fr), counter(heading).display(it.numbering), it.body)
  }

  show heading.where(level: 1): it => {
    set text(font: sans, size: 10pt, weight: "bold")
    block(above: 20.2pt, below: 5.3pt, sticky: true, numbered(it, 17.85pt))
  }
  show heading.where(level: 2): it => {
    set text(size: 9pt, weight: "bold")
    set par(leading: 2.8pt)
    block(above: 21.1pt, below: 5.6pt, sticky: true, numbered(it, 18pt))
  }
  show heading.where(level: 3): it => {
    set text(size: 8pt, weight: "bold")
    let num = if it.numbering != none {
      counter(heading).display(it.numbering) + h(0.5em)
    }
    block(above: 15pt, below: 6pt, sticky: true, num + it.body)
  }
  show heading.where(level: 4): it => {
    set text(size: 8pt, weight: "regular", style: "italic")
    block(above: 8pt, below: 4pt, sticky: true, it.body)
  }

  set enum(
    numbering: (..n) => box(width: 19.5pt, numbering("(1)", n.pos().last())),
    number-align: start,
    indent: _indent,
    body-indent: 0pt,
    spacing: leading + 3pt,
  )
  set list(
    marker: box(width: 10.2pt, sym.bullet),
    marker-align: start,
    indent: _indent,
    body-indent: 0pt,
    spacing: leading + 3pt,
  )
  show selector.or(list, enum): set block(above: 8pt, below: 8pt)

  set math.equation(numbering: "(1)", supplement: [Eq.])
  show math.equation.where(block: true): set block(above: 8pt, below: 8pt)
  show ref: it => {
    let el = it.element
    if el == none or el.func() != math.equation { return it }
    link(el.location(), [#el.supplement~#counter(math.equation).display(el.numbering, at: el.location())])
  }

  set figure(placement: auto, gap: fig-gap)
  show figure: set block(breakable: false)
  set figure.caption(position: bottom)
  show figure.where(kind: image): set figure(supplement: [Fig.])
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.caption: it => {
    set par(justify: true, first-line-indent: 0pt)
    let label = [#it.supplement #context it.counter.display(it.numbering).]
    align(left)[#strong(label) #it.body]
  }
  show figure: set par(leading: _tight, spacing: _tight)
  show figure.where(kind: image): set text(7pt)
  show figure.where(kind: table): set text(8pt)
  show figure.where(kind: table): set align(left)

  set table(
    stroke: (_, y) => if y == 0 { (bottom: _thin) },
    inset: (left: 0pt, right: 1.2em, y: table-y),
    align: left,
  )
  show table: it => block(
    width: 100%, stroke: (top: _thin, bottom: _thin), inset: (y: 2pt), it,
  )

  set bibliography(style: "elsevier-harvard", title: [References])
  show bibliography: set text(7pt)
  show bibliography: set par(justify: true, first-line-indent: 0pt, leading: _tight, spacing: _tight)

  let info = {
    set text(8pt)
    set par(leading: 4pt)
    align(right, context {
      let start = counter(page).get().first()
      let end = counter(page).final().first()
      [#emph(journal), #year, #start–#end \
        doi: #doi \
        Advance Access Publication Date: #publication-date \
        #category]
    })
  }

  let abstract-block = if abstract != none {
    set text(font: sans, size: 9pt)
    set par(first-line-indent: 0pt, leading: _tight, spacing: _tight)
    block(above: 16pt, below: 0pt, text(10pt, weight: "bold")[Abstract])
    v(1.9pt)
    if type(abstract) == dictionary {
      for (key, value) in abstract [
        #strong(key + ":") #value

      ]
    } else { abstract }
  }

  let front = block(width: 100% - _front-inset, {
    set par(first-line-indent: 0pt, justify: false, spacing: 0pt)
    v(3.2pt)
    info
    v(14pt)
    line(length: 100%, stroke: _thick)
    v(11.3pt)
    text(font: sans, size: 14pt, style: "italic", subject)
    v(7.2pt)
    {
      set text(font: sans, size: 18pt, weight: "bold")
      set par(leading: 3pt)
      show std.title: set text(size: 18pt, weight: "bold")
      show std.title: set block(above: 0pt, below: 0pt)
      std.title()
    }
    v(8pt)
    text(12pt, _author-line(authors))
    if affiliations.len() > 0 {
      v(8.7pt)
      text(9pt, _affiliation-line(affiliations))
    }
    if authors.any(a => a.at("corresponding", default: false)) {
      v(8.7pt)
      text(8.5pt)[\*To whom correspondence should be addressed.]
    }
    if editor != none {
      v(9.9pt)
      text(8.5pt)[Associate Editor: #editor]
    }
    if history != none {
      v(6.5pt)
      text(8pt, [Received on ] + history.received + [; revised on ]
        + history.revised + [; accepted on ] + history.accepted)
    }
    abstract-block
    v(11pt)
    line(length: 100%, stroke: _thick)
  })

  place(top, float: true, scope: "parent", clearance: 41.5pt, front)

  body
}
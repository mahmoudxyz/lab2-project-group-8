#import "bioinformatics.typ": bioinformatics, tablenote

#show: bioinformatics.with(
  title: [This is a title],
  short-title: [Short title],
  subject: [Subject Section],
  category: [Manuscript Category],
  authors: (
    (name: "Corresponding Author", affiliation: 1, corresponding: true),
    (name: "Co-Author", affiliation: 2),
    (name: "Co-Author", affiliation: 2, corresponding: true),
  ),
  affiliations: (
    [Department, Institution, City, Post Code, Country],
    [Department, Institution, City, Post Code, Country.],
  ),
  // running-authors: [Sample _et al._],   // default: built from `authors`
  editor: [XXXXXXX],
  history: (received: [XXXXX], revised: [XXXXX], accepted: [XXXXX]),
  abstract: (
    "Motivation": lorem(45),
    "Results": lorem(35),
    "Availability and implementation": lorem(18),
    "Contact": link("mailto:name@bio.com")[name\@bio.com],
    "Supplementary information": [Supplementary data are available at _Bioinformatics_ online.],
  ),
  keywords: ("bioinformatics", "template"),
  year: [2026],
  // copyright: [© The Author 2026. Published by Oxford University Press. All rights reserved.],
  // line-numbers: true,
)

= Introduction

#lorem(40) @fig:fpo shows that the above method #lorem(12) @Bag01 wants to
know about … text follows.

$ sum x + y = Z $ <eq:sum>

#lorem(60)

= Approach

@eq:sum #lorem(30) #cite(<Boffelli03>, form: "prose") might want to know
about text text text text. #lorem(50)

= Methods

#lorem(70) Several earlier approaches @Yoo03 @Cre03 #lorem(30)

- for a bulleted list, use `-`
- for a bulleted list, use `-`
- for a bulleted list, use `-`

#lorem(90)

#lorem(80)

== This is subheading

#lorem(110)

=== This is subsubheading

#lorem(70)

+ this is an item, use `+`
+ this is an item, use `+`
+ this is an item, use `+`

#lorem(60) The probability of state $mu$ is

$ Pr(mu) = a_mu \/ sum_j a_j $ <eq:pr>

#lorem(100)

#figure(
  table(
    columns: (auto, 1fr, auto, auto, auto),
    table.header[$|S|$][Predicted cost][Timing][Predicted speed][Speed],
    [1], [$S 2^19.20$ (100%)], [68m43s], [1.00], [1.00],
    [2], [$2^9.10 + 2^19.10$ (\~50%)], [35m13s], [2.00], [1.95],
    [4], [$2^19.20$ (100%)], [68m43s], [1.00], [1.00],
    [10], [$2^9.10 + 2^19.10$ (\~50%)], [35m13s], [2.00], [1.95],
    [20], [$2^19.20$ (100%)], [68m43s], [1.00], [9.5],
  )
  + tablenote[This is a table footnote. This is a table footnote sample text.],
  caption: [Benchmark results of the cascade oscillators model],
) <tab:bench>

#figure(
  rect(width: 100%, height: 100pt, fill: gray),  // replace with image("fig1.png")
  caption: [Relation between $tau$ and $t$. This example has only two
    continuous Steppers, $S_1$ and $S_2$.],
) <fig:fpo>

#lorem(120)

== Test1

#lorem(100)

= Discussion

#lorem(80) @tab:bench shows that #lorem(40)

= Conclusion

(@tab:bench) #lorem(90) @Alexandrescu01 @Dormand80 @Leh86 @Aut00 @Bar20

#lorem(60)

#heading(numbering: none)[Acknowledgements]

#lorem(20)

#heading(numbering: none)[Funding]

This work has been supported by the …

_Conflict of Interest:_ none declared.

#bibliography("refs.bib")

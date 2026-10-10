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

Signal peptides are short N-terminal amino acid sequences that target nascent secretory and membrane proteins to the endoplasmic reticulum membrane in eukaryotes. During or immediately after translocation across the membrane, the signal peptide is cleaved by signal peptidase complexes, releasing the mature functional protein into the secretory pathway. Structurally, canonical signal peptides exhibit a conserved tripartite architecture comprising a positively charged amino-terminal region (n-region), a central hydrophobic core forming an alpha-helix (h-region), and a neutral, slightly polar carboxy-terminal region (c-region) that defines the cleavage site.

Accurate identification of signal peptides and precise cleavage site determination are fundamental tasks in computational biology and functional genomics. Experimental verification through Edman degradation or mass spectrometry remains resource-intensive and difficult to scale across newly sequenced proteomes. Developing automated computational predictors capable of distinguishing secretory signals from non-secretory cytosolic or nuclear sequences is therefore critical for proteome annotation and recombinant protein production.

= Approach

To address signal peptide prediction systematically, our methodology is structured into benchmark dataset curation, motif analysis, and progressive statistical modeling. We first establish a high-confidence ground truth dataset derived from manually curated eukaryotic proteins in UniProtKB/Swiss-Prot, enforcing strict experimental evidence criteria to eliminate computational annotation artifacts.

Building upon this curated data, we implement a classical position-specific weight matrix method based on the von Heijne statistical framework. This baseline method captures residue preference around the cleavage boundary, focusing particularly on small, uncharged residues at positions -3 and -1 relative to the cleavage site. To evaluate model robustness and guard against sequence redundancy bias, we employ stratified cross-validation strategies, setting a measurable performance foundation for subsequent feature extraction, sliding-window representations, and machine learning classifiers such as support vector machines.






= Methods
== UniProt Retrieval Strategy

To create our benchmark dataset for signal peptide prediction, we designed targeted queries on the UniProtKB/Swiss-Prot database through the UniProt search interface and REST API. We selected manually reviewed entries and restricted the taxonomic scope to eukaryotic proteins (Taxonomy ID 2759). When configuring the download format, we selected specific data fields including the UniProt Accession, Entry Name, Organism, Sequence, Length, Subcellular Location, and detailed Feature annotations covering signal peptides and transmembrane regions.

For the positive class, we searched for eukaryotic proteins with an annotated signal peptide feature (ft_signal). To keep only high-confidence sequences, we filtered entries by experimental evidence, requiring codes ECO:0000269 (experimental evidence) or ECO:0000305 (curator inference from literature). We excluded sequence fragments and organellar transit peptides directed to mitochondria or chloroplasts. This selection ensured that each positive sequence carries a verified canonical secretory signal peptide and an unambiguously positioned cleavage site.

For the negative class, we selected eukaryotic proteins experimentally verified to reside in intracellular non-secretory compartments, targeting cytoplasmic and nuclear localizations. We explicitly filtered out proteins annotated with signal peptides, transit peptides, or transmembrane segments overlapping the N-terminal region. By downloading complete sequences alongside their detailed subcellular annotations, we ensured that the negative set represents true non-secretory proteins without contamination from secretory pathways.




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

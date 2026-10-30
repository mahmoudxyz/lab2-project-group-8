#import "bioinformatics.typ": bioinformatics, tablenote

#show: bioinformatics.with(
  title: [Predicting signal peptide using support vector machine],
  short-title: [Predicting signal peptide using support vector machine],
  subject: [Bioinformatics],
  category: [Manuscript Category],
  authors: (
    (name: "Lama Alwanas", affiliation: 1),
    (name: "Mahmoud Ahmed Mohamed Mohamed Ibrahim", affiliation: 1),
    (name: "Mozdeh", affiliation: 1),
  ),
  affiliations: (
    [Bioinformatics, Bologna University, Italy],
  ),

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



= Approach


= Methods

== Data collection and UniProt retrieval

Sequences were retrieved from UniProtKB/Swiss-Prot (reviewed entries only) to build two datasets: proteins with an experimentally verified signal peptide (SP) and proteins without one. Both queries shared the same baseline: eukaryotic origin (taxonomy ID 2759), non-fragment entries, protein-level existence evidence, and length $>=$ 40 residues. Each dataset was exported as a TSV file (annotations) and a FASTA file (sequences).

Positives were selected with `ft_signal_exp:*`. Since SP features in UniProt start at position 1, the end coordinate gives both the SP length and the cleavage site. We kept a protein only if this end position was exactly defined (dropping "?" and "not cleaved" entries), the SP was $>=$ 14 residues long, and the evidence was experimental (ECO:0000269).

Negatives were required to have no SP annotation at any evidence level (`NOT ft_signal:*`), and experimental localization in the cytosol, nucleus, mitochondrion, plastid, peroxisome or cell membrane (`cc_scl_term_exp`: SL-0091, SL-0191, SL-0173, SL-0209, SL-0204, SL-0039). Cell membrane proteins were kept on purpose, as they are hard negatives: an N-terminal transmembrane (TM) helix can resemble an SP. Each negative was therefore flagged if a TM helix started within the first 90 residues. These proteins were flagged, not removed, so their effect can be assessed during evaluation.

This gave 2,961 positive and 20,974 negative raw sequences (@tab:raw). Among the negatives, 2,531 (about 12%) had a TM helix starting within the first 90 residues and 18,443 did not. All filtered records, with annotations and flags, were stored in a DuckDB database.

#figure(
  placement: none,
  table(
    columns: 3,
    align: (left, right, right),
    table.header[*Set*][*Raw sequences*][*TM helix in first 90 aa*],
    [Positive (SP)], [2,961], [n/a],
    [Negative (no SP)], [20,974], [2,531 yes / 18,443 no],
  ),
  caption: [Raw sequences per dataset after UniProt retrieval and filtering.],
) <tab:raw>


== Redundancy reduction and data splitting

To avoid data leakage, redundancy was removed before splitting. Positive and negative sequences were clustered separately with MMseqs2 (30% minimum identity, 40% minimum coverage on both query and target. Both thresholds are needed, since identity alone can be met by a short shared motif and coverage alone by a long alignment of unrelated regions. The 30% limit corresponds to the "twilight zone" below which proteins may no longer share structure or function, and connected components are the most conservative option: sequences are grouped if linked by any chain of similarities. One representative per cluster was kept, and its metadata were recovered from the original TSV files. This reduced positives from 2,961 to 1,102 and negatives from 20,974 to 9,084.

The representatives were split at random, stratified by class and with a fixed seed, into a training set (80%; 882 positive, 7,266 negative) and a held-out benchmark set (20%; 220 positive, 1,818 negative), both keeping about 11% positives. A separate benchmark is needed because cross-validation alone is optimistic: hyperparameters are tuned on the same data and each fold model sees a slightly different subset. The benchmark is therefore used only once, on the final models. The TM-within-90 flag was not used for splitting, and hard negatives fell proportionally in both sets (747 training, 183 benchmark; about 10% each), so performance on them can be reported separately.

The training set was further divided into five stratified folds for cross-validation and hyperparameter optimization, each keeping the class ratio (about 10.8% positives, 1,629 to 1,630 sequences). Fold indices were stored in the `clustered` table of the DuckDB database, and both sets were exported as TSV and FASTA files.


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
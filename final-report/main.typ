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

Our approach combines biological domain knowledge with machine learning to build an accurate predictor for signal peptides and their cleavage sites. We divide our pipeline into four main steps: dataset curation, numerical feature extraction, feature selection, and supervised classification.

First, we establish a clean eukaryotic ground truth dataset from UniProtKB/Swiss-Prot, applying strict experimental filters to avoid annotation noise. Second, because machine learning models require numerical inputs, we convert protein sequences into feature vectors. We use a sliding window strategy to capture local context around candidate cleavage positions, encoding amino acids with one-hot vectors and physicochemical properties such as hydrophobicity. In addition, we implement the classic von Heijne weight matrix method as an interpretable statistical baseline.

Third, high-dimensional representations can introduce noise and cause overfitting. As non-linear models like Support Vector Machines (SVM) with RBF kernels are sensitive to noisy dimensions, we perform feature selection using techniques such as Random Forest importance to identify the most informative properties. To prevent data leakage and optimistic bias, we evaluate our models using a nested cross-validation protocol, ensuring that feature selection and hyperparameter choices take place strictly inside the training folds.


= Methods
== UniProt Retrieval Strategy

To construct a rigorous benchmark dataset for signal peptide identification and cleavage site prediction, targeted queries were executed against the UniProtKB/Swiss-Prot database using the UniProt search interface and REST API. The taxonomic scope was restricted to manually reviewed eukaryotic proteins (Taxonomy ID 2759) with experimental protein existence evidence (existence:1) and a minimum length threshold of 40 residues (length:[40 TO *]).

For the positive class, we queried full-length eukaryotic entries carrying signal peptide features validated by experimental evidence (ECO:0000269 or ECO:0000305). Organellar transit peptides (mitochondria and chloroplasts) and partial fragment sequences were strictly excluded. Programmatic curation and standard amino acid validation established a finalized set of 2,961 positive sequences with experimentally confirmed cleavage sites.

For the negative class, we applied a stringent multi-compartment exclusion strategy to prevent contamination from dual-localized or secretly translocated proteins. Candidate sequences were required to have experimental evidence in five non-secretory compartments: cytoplasm (SL-0091), nucleus (SL-0191), nucleolus (SL-0173), cytosol (SL-0209), and centrosome (SL-0204). Crucially, we enforced a negative constraint excluding any protein annotated with localization to secretory pathways, including the endoplasmic reticulum (SL-0095), Golgi apparatus (SL-0132), extracellular space (SL-0112), and cell membrane (SL-0243), alongside entries flagged with signal peptide annotations. This query initially yielded 20,975 entries. Downstream programmatic sequence hygiene removed a single ambiguous non-standard amino acid entry, finalizing the negative cohort at 20,974 sequences. Furthermore, tracking N-terminal transmembrane helices within the first 90 residues partitioned the negative set into 18,443 transmembrane-free sequences and 2,531 transmembrane-containing sequences, resulting in 23,935 total sequences stored in our local DuckDB database (analysis.duckdb).


== Redundancy Reduction and Dataset Splitting

High sequence similarity between training and test sets can cause data leakage and lead to overly optimistic performance estimates. To ensure independent datasets, we removed sequence redundancy using the MMseqs2 tool with connected-component clustering. Following strict homology guidelines, we clustered positive and negative sequences separately using a 30% sequence identity threshold and a 40% bidirectional alignment coverage threshold. For each identified cluster, only a single representative sequence was retained.

After clustering, the non-redundant dataset comprised 10,186 representative sequences. We partitioned these sequences into a training set (80%) and an independent benchmarking holdout set (20%) while preserving the proportion of positive and negative classes. The resulting training set contains 8,148 sequences, which was further split into 5 stratified folds for cross-validation experiments and hyperparameter tuning. The benchmarking set contains 2,038 unseen sequences, reserved exclusively for final blind evaluation.


== Sequence Redundancy Reduction via Clustering

To prevent sequence homology bias and avoid overoptimistic performance evaluations, we clustered the curated sequences using MMseqs2. For each cluster, a single representative sequence was extracted alongside its associated metadata. Redundancy reduction compressed the positive set from 2,961 initial entries to 1,102 cluster representatives. Similarly, the negative cohort was reduced from 20,974 to 9,084 representative sequences, of which 930 contain transmembrane helices within their first 90 residues. In total, 10,186 non-redundant protein sequences were compiled into our local DuckDB database (clustered table).


== Dataset Partitioning and Stratified Cross-Validation Scheme

The non-redundant dataset was partitioned into an 80% training set and a 20% independent benchmark test set using stratified random sampling with a fixed seed (random_state=42) to preserve the original class ratio. This split allocated 8,148 proteins to the training set (882 positive and 7,266 negative entries) and 2,038 proteins to the benchmark set (220 positive and 1,818 negative entries). The distribution of negative proteins with N-terminal transmembrane regions was proportionally preserved, with 747 in the training set and 183 in the benchmark set.

To facilitate hyperparameter optimization and model validation without touching the held-out benchmark data, the 8,148 training sequences were further partitioned into a 5-fold stratified cross-validation scheme. Each fold contains approximately 1,630 sequences with an identical positive class proportion (~10.8% to 10.9%), ensuring balanced training and validation splits across all downstream model evaluations.


== Exploratory Data Analysis and Sequence Statistics

Following redundancy reduction and dataset partitioning, we performed exploratory statistical profiling across the curated sequences to evaluate their biochemical, taxonomic, and structural characteristics prior to predictive modeling.

First, amino acid frequency distributions revealed clear divergence between secretory signal peptides and non-secretory controls (@fig-aa-comp). Precursor signal peptides demonstrate pronounced enrichment in small and aliphatic hydrophobic residues—predominantly leucine (14.8%), alanine (10.4%), and serine (7.7%)—which form the structural core of the hydrophobic h-region and cleavage boundaries. In contrast, negatively charged residues such as aspartic acid and glutamic acid are depleted across positive N-termini compared to intracellular sequences.

Second, taxonomic profiling showed that our non-redundant collection encompasses 446 distinct eukaryotic species, led by heavily annotated model systems including _Homo sapiens_ (2,726 entries), _Saccharomyces cerevisiae_ (1,608 entries), and _Arabidopsis thaliana_ (1,289 entries). As illustrated in @fig-kingdom, the stratified 80/20 partitioning rigorously preserved kingdom proportions across both sets, consisting of ~62.0% Metazoa, ~23.6% Fungi, and ~14.3% Viridiplantae (Plants). Furthermore, while model organisms dominate the sample size, 285 out of the 446 species are singletons with a single sequence representative, highlighting wide evolutionary diversity. Sequence uniqueness checks also confirmed zero duplicate entries across the clustered repository.

Third, a comprehensive evaluation of precursor sequence lengths revealed a marked distributional disparity between secretory and non-secretory classes (@fig-length). Signal peptide-bearing positive proteins display a compact length profile, with a lower quartile ($Q_1$) of 156 residues, a median of 265 residues, an upper quartile ($Q_3$) of 473 residues, and a maximum of 2,218 residues. In sharp contrast, non-secretory negative proteins span a substantially broader distribution, exhibiting a $Q_1$ of 236 residues, a median of approximately 450 residues, a $Q_3$ of 764 residues, and extreme lengths exceeding 7,300 residues. This significant disparity reflects fundamental biological constraints: secretory precursors predominantly comprise compact globular domains, peptide hormones, and extracellular factors, whereas intracellular proteins frequently assemble into extensive multi-subunit enzymatic or cytoskeletal machineries. As observed during exploratory analysis, the fact that over 50% of positive proteins are substantially shorter than negative controls makes sequence length an informative discriminative feature for downstream classification. Finally, feature integrity checks confirmed that cleavage site annotations were strictly confined to the 1,102 positive entries, while N-terminal transmembrane helices were tracked exclusively within the negative set (930 entries, representing 10.2% challenging decoy proteins).

#figure(
  image("fig_aa_composition.png", width: 95%),
  caption: [Comparative amino acid percentage composition between verified eukaryotic signal peptides (positive) and non-secretory intracellular proteins (negative).],
) <fig-aa-comp>

#figure(
  image("fig_kingdom_split.png", width: 85%),
  caption: [Proportional distribution of eukaryotic kingdoms across the training (80%) and benchmark (20%) datasets.],
) <fig-kingdom>

#figure(
  image("fig_length_distribution.png", width: 75%),
  caption: [Comparison of precursor sequence length distributions between secretory (positive) and non-secretory (negative) proteins represented as an IQR box plot, highlighting median and quartile spans.],
) <fig-length>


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

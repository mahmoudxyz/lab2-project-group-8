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

= Abstract

Signal peptides are short N-terminal sequences that direct proteins into the secretory pathway. Finding them, and finding where they are cut, is an important step in genome annotation. In this work, we built a clean benchmark for eukaryotic signal peptide prediction from UniProtKB/Swiss-Prot. The positive class has 2,961 proteins with an experimentally verified signal peptide and a known cleavage site. The negative class has 20,974 proteins with experimental evidence for a non-secretory localization and no signal peptide annotation. After MMseqs2 clustering at 30% identity, 10,186 non-redundant sequences remained (10.8% positive). They were split into a training set (8,148) and a blind benchmark set (2,038), and the training set was divided into five stratified folds. Exploratory analysis showed that signal peptides are short (median 22 residues), rich in leucine and alanine, and poor in charged residues. Their cleavage sites show a strong preference for small residues at positions −3 and −1. Positive proteins are also shorter than negative proteins. The two sets have very similar class, kingdom and length distributions. These observations will guide the feature design for the prediction models. This report covers only the data and exploratory stage. The classical von Heijne method, the machine learning models and their comparison are still in progress, so no conclusions about prediction performance can be drawn yet.

= Introduction

Signal peptides are short N-terminal amino acid sequences. They guide new secretory and membrane proteins to the endoplasmic reticulum (ER) membrane in eukaryotes. During or right after translocation, signal peptidase cuts the signal peptide off, and the mature protein continues in the secretory pathway. A typical signal peptide has three parts: a positively charged n-region, a hydrophobic h-region that forms an alpha-helix, and a short polar c-region that contains the cleavage site.
Finding signal peptides and their exact cleavage sites is a basic task in computational biology. Experimental methods, such as Edman degradation or mass spectrometry, are slow and costly for newly sequenced proteomes. Therefore, computational predictors are needed. They must separate secretory proteins from cytosolic and nuclear proteins, and they must locate the cleavage site. Classical methods use position-specific weight matrices [1], and recent tools use deep learning [2].
In this study, we combine biological knowledge with machine learning to build a signal peptide predictor. This report describes the first part of the project: building a reliable dataset and studying its properties. The project is still in progress, and the prediction methods have not been run yet. The next parts will use a sliding window around candidate cleavage positions, with one-hot and physicochemical features (for example, hydrophobicity). We will also implement the classical von Heijne weight-matrix method as an interpretable baseline, and we will compare its results with the machine learning models. We will use Random Forest importance for feature selection and a Support Vector Machine (SVM) with an RBF kernel for classification, evaluated by nested cross-validation.

= Approach

Our approach combines biological domain knowledge with machine learning to build an accurate predictor for signal peptides and their cleavage sites. We divide our pipeline into four main steps: dataset curation, numerical feature extraction, feature selection, and supervised classification.

First, we establish a clean eukaryotic ground truth dataset from UniProtKB/Swiss-Prot, applying strict experimental filters to avoid annotation noise. Second, because machine learning models require numerical inputs, we convert protein sequences into feature vectors. We use a sliding window strategy to capture local context around candidate cleavage positions, encoding amino acids with one-hot vectors and physicochemical properties such as hydrophobicity. In addition, we implement the classic von Heijne weight matrix method as an interpretable statistical baseline.

Third, high-dimensional representations can introduce noise and cause overfitting. As non-linear models like Support Vector Machines (SVM) with RBF kernels are sensitive to noisy dimensions, we perform feature selection using techniques such as Random Forest importance to identify the most informative properties. To prevent data leakage and optimistic bias, we evaluate our models using a nested cross-validation protocol, ensuring that feature selection and hyperparameter choices take place strictly inside the training folds.


= Methods
2.1Data source and selection criteria
All proteins were retrieved from UniProtKB/Swiss-Prot [3] using the UniProt REST API. Both classes share the same basic filters: manually reviewed entries (reviewed:true), eukaryotes (taxonomy_id:2759), protein-level evidence of existence (existence:1), no fragments (fragment:false), and length of at least 40 residues. The extra criteria for each class are shown in Table 1.



For positive proteins, the signal peptide always starts at position 1. Therefore, the end position of the signal feature is both the signal peptide length and the cleavage site. For each protein, we also stored the accession, organism, length and sequence. The kingdom was taken from the taxonomic lineage (Metazoa, Fungi, Plants or Other Eukaryota).
Negative proteins with an N-terminal transmembrane (TM) helix are important “hard negatives”. Their hydrophobic helix can look similar to the h-region of a signal peptide. Because cell-membrane proteins are part of the negative query, our negative set contains such proteins. We marked them with the tm_within_90 flag so that we can study them separately.
Results were downloaded page by page (500 entries per page) with automatic retries for temporary server errors. To speed up the large negative query, we also split it into non-overlapping length ranges and downloaded the ranges in parallel. The final datasets were saved as TSV and FASTA files and loaded into a local DuckDB database.
The retrieval gave 2,961 positive and 20,974 negative proteins (23,935 in total). Among the negatives, 2,531 had an N-terminal TM helix and 18,443 did not.

2.2Redundancy reduction
Similar sequences in the training and test sets can make the results look better than they really are. To avoid this, we clustered the sequences with MMseqs2 [4] using connected-component clustering. Positive and negative sequences were clustered separately, with a minimum sequence identity of 30% and a minimum bidirectional alignment coverage of 40%. One representative sequence was kept for each cluster, and its metadata was recovered by matching accessions.
Clustering reduced the positive set from 2,961 to 1,102 sequences and the negative set from 20,974 to 9,084 sequences (Table 2). Of the negative representatives, 930 have an N-terminal TM helix. No duplicate sequences remained

2.3Train and benchmark split, and cross-validation
The clustered data were split into a training set (80%) and an independent benchmark set (20%). We used stratified random sampling with a fixed seed (random_state=42) to keep the class ratio. Because clustering was done before splitting, sequences in the two sets are not more than 30% identical to each other (within the clustering coverage rule).
2
The benchmark set was not used for any model choice and is reserved for the final blind evaluation. The training set was divided into five stratified folds (also with seed 42) for hyperparameter tuning and validation. Each fold has 1,629 or 1,630 proteins, and the positive rate is 10.8–10.9% in every fold






3Results: exploratory data analysis
3.1Dataset composition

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

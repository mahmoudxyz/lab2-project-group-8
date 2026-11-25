#import "bioinformatics.typ": bioinformatics, tablenote

#show: bioinformatics.with(
  title: [Predicting signal peptide using support vector machine],
  short-title: [Predicting signal peptide using support vector machine],
  subject: [Bioinformatics],
  category: [Bioinformatics],
  authors: (
    (name: "Lama Alwanas", affiliation: 1),
    (name: "Mahmoud Ahmed Mohamed Mohamed Ibrahim", affiliation: 1),
    (name: "Mozhdeh Asadimonfared", affiliation: 1),
    (name: "Salman Ahmad", affiliation: 1),
  ),
    running-authors: [Alwanas, Ibrahim,  Asadimonfared and Ahmad],
  affiliations: (
    [Bioinformatics, Bologna University, Italy],
  ),

abstract: (
  "Motivation": [Signal peptides (SPs) direct proteins to the secretory pathway, and predicting them is a key step in functional annotation. We compare a von Heijne weight matrix with a support vector machine (SVM) trained on physico-chemical features of the protein N-terminus.],
  "Results": [On a non-redundant eukaryotic benchmark, the SVM reaches an MCC of 0.887, against 0.662 for the baseline. It also lowers the false-positive rate on proteins with an N-terminal transmembrane helix from 25.1% to 8.2%.],
  "Availability and implementation": [Code and data are available at #link("https://github.com/mahmoudxyz/lab2-project-group-8/")[https://github.com/mahmoudxyz/lab2-project-group-8/]
  .],
 "Contact": [
  #link("mailto:lama.alwannas@studio.unibo.it")[Alwanas],
  #link("mailto:mahmoud.ahmedmohamed@studio.unibo.it")[Ibrahim],
  #link("mailto:mozhde.asadimonfared@studio.unibo.it")[Asadimonfared],
  #link("mailto:salman.ahmad11@studio.unibo.it")[Ahmad]

],
  "Supplementary information": [Supplementary data are available at #link(
    "https://github.com/mahmoudxyz/lab2-project-group-8/tree/main/supplementary-data")[github.com/mahmoudxyz/lab2-project-group-8/tree/main/supplementary-data].],
),
  year: [2026],
)

= Introduction

Signal peptides (SPs) are short N-terminal sequences that direct proteins into the secretory pathway. In eukaryotes, proteins carrying an SP enter the endoplasmic reticulum and then reach the plasma membrane or the extracellular space through the Golgi. The SP is typically 20 to 30 residues long and is usually cleaved off by a signal peptidase. SPs share an n-h-c architecture: a positively charged n-region near the N-terminus, a hydrophobic h-region forming an $alpha$-helix of about 6 to 15 residues, and a c-region that contains the cleavage site and is made of small uncharged residues. The cleavage site has only a weak common motif, Ala-x-Ala, with small residues at positions $-3$ and $-1$.

Knowing whether a protein carries an SP is a key step in functional annotation and in predicting subcellular localization. Experimental localization methods are labour-intensive, time-consuming and limited by reagent availability, so scalable, fast and reproducible in silico predictors are needed.

SP prediction has evolved from scoring matrices to feature-based machine learning and, more recently, deep learning. The first methods were weight matrices by von Heijne @vonHeijne83 @vonHeijne86, followed by feature-based models such as McGeoch's @McGeoch85 and SVM classifiers @Cai03. State-of-the-art tools such as DeepSig @Savojardo18 and SignalP 6.0 @Teufel22 rely on deep learning and protein language models. A persistent difficulty is the confusion with N-terminal transmembrane (TM) helices: the hydrophobic h-region resembles a TM $alpha$-helix, so TM proteins can be misclassified as secretory @Petersen11.

In this work we compare two approaches on the same data and the same splits: a von Heijne weight matrix as a baseline, and a support vector machine (SVM) trained on physico-chemical features of the protein N-terminus, with feature selection by random forest. We build a non-redundant dataset of eukaryotic proteins from UniProtKB/Swiss-Prot, evaluate both methods by cross-validation and on a held-out benchmark set, and study separately their errors on TM proteins. The SVM clearly outperforms the baseline, and most of its remaining false positives are TM proteins.

= Materials and Methods

== Data collection

Sequences were retrieved from UniProtKB/Swiss-Prot (reviewed entries only) to build two datasets: proteins with an experimentally verified signal peptide (SP) and proteins without one. Both datasets shared the same baseline criteria: eukaryotic origin, non-fragment entries, evidence at protein level, and a length of at least 40 residues.

Positives were proteins with an experimentally supported SP annotation. Since SP features in UniProt start at position 1, the end coordinate gives both the SP length and the cleavage site. We kept a protein only if this end position was exactly defined (excluding uncertain and "not cleaved" annotations) and the SP was at least 14 residues long.

Negatives were proteins with no SP annotation at any evidence level and with experimentally verified localization in the cytosol, nucleus, mitochondrion, plastid, peroxisome or cell membrane. Cell membrane proteins were kept on purpose, as they are hard negatives: an N-terminal transmembrane (TM) helix can resemble an SP. Each negative was therefore flagged if a TM helix started within the first 90 residues. These proteins were flagged, not removed, so their effect can be assessed during evaluation.

This gave 2,961 positive and 20,974 negative raw sequences (@tab:raw). Among the negatives, 2,531 (about 12%) had a TM helix starting within the first 90 residues and 18,443 did not.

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

== Data preprocessing

To avoid data leakage, redundancy was removed before splitting. Positive and negative sequences were clustered separately with MMseqs2 (30% minimum identity, 40% minimum coverage on both query and target). Both thresholds are needed, since identity alone can be met by a short shared motif and coverage alone by a long alignment of unrelated regions. The 30% limit corresponds to the "twilight zone" below which proteins may no longer share structure or function, and connected components are the most conservative option: sequences are grouped if linked by any chain of similarities. One representative per cluster was kept. This reduced positives from 2,961 to 1,102 and negatives from 20,974 to 9,084.

The representatives were split at random, stratified by class and with a fixed seed, into a training set (80%; 882 positive, 7,266 negative) and a held-out benchmark set (20%; 220 positive, 1,818 negative), both keeping about 11% positives. A separate benchmark is needed because cross-validation alone is optimistic: hyperparameters are tuned on the same data and each fold model sees a slightly different subset. The benchmark is therefore used only once, on the final models. The TM-within-90 flag was not used for splitting, and hard negatives fell proportionally in both sets (747 training, 183 benchmark; about 10% each), so performance on them can be reported separately.

The training set was further divided into five stratified folds for cross-validation and hyperparameter optimization, each keeping the class ratio (about 10.8% positives, 1,629 to 1,630 sequences).


== Data analysis

After redundancy removal, the dataset contains 10,186 sequences from 446 organisms, 285 of which appear only once. Humans (2,726 sequences), yeast (1,608), _Arabidopsis_ (1,289) and mouse (1,224) dominate, so the models will mostly learn from well-studied species. The training and benchmark sets have the same class balance, protein length, SP length, share of hard negatives and kingdom mix (@tab:split), so the benchmark is a fair test. Summary statistics of the two classes are in @tab:stats, and further plots are in the Supplementary Material.

#figure(
  placement: none,
  table(
    columns: 3,
    align: (left, right, right),
    table.header[*Feature*][*Positive (SP)*][*Negative*],
    [Sequences], [1,102], [9,084],
    [Median protein length (aa)], [274.5], [425],
    [Mean protein length (aa)], [399.5], [579.1],
    [Median SP length (aa)], [22], [n/a],
    [Mean SP length (aa)], [23.0], [n/a],
    [TM helix in first 90 aa], [n/a], [930 (10.2%)],
  ),
  caption: [Summary statistics of the clustered dataset (training and benchmark combined). SP length is the position of the cleavage site. The TM row counts the hard negatives.],
) <tab:stats>

#figure(
  placement: none,
  table(
    columns: 3,
    align: (left, right, right),
    table.header[*Feature*][*Training*][*Benchmark*],
    [Sequences], [8,148], [2,038],
    [Positives (%)], [10.8], [10.8],
    [Median protein length (aa)], [412.0], [410.5],
    [Mean SP length (aa)], [22.8], [23.5],
    [Hard negatives (% of negatives)], [10.3], [10.1],
    [Metazoa (%)], [55.5], [55.7],
    [Fungi (%)], [25.6], [25.9],
    [Plants (%)], [16.8], [16.6],
    [Other Eukaryota (%)], [2.2], [1.8],
  ),
  caption: [Comparison of the training and benchmark sets.],
) <tab:split>

*Protein length.* SP proteins are shorter than negatives, with a median protein length of 274.5 aa against 425 aa (@fig:length). The two distributions only partly overlap, so length is a useful but not sufficient feature. The hard negatives are also shorter than the other negatives (median 327 aa against 440 aa), so length alone cannot separate them from true SPs.

#figure(
  placement: none,
  image("figures/length_kde.png", width: 80%),
caption: [Protein length of positive and negative proteins (box plots). Boxes show the quartiles, the line the median, and whiskers extend up to 1.5 × IQR beyond the box, limited to the data range. Outliers are not shown.],
) <fig:length>

*Signal peptide length and kingdom.* SPs are short, with a median length of 22 aa and most between 15 and 30 aa, which supports describing each protein by its N-terminal region only. Plant SPs are slightly longer (mean 25.3 aa) than fungal ones (21.5 aa). The fraction of SP proteins also depends on the kingdom, from 15.4% in Metazoa to 3.7% in Fungi.

*Amino acid composition.* Compared with the negative proteins, the SP region (from residue 1 to the cleavage site) is enriched in M, L and A (2.9x, 2.3x and 2.1x) and depleted in the charged residues E and D  (@fig:comp). This matches the hydrophobic h-region of the n-h-c architecture. Non-standard residues (X, U) occur at near-zero frequency, so they are ignored in the composition features, and any cleavage-site window containing them is discarded.

#figure(
  placement: none,
  image("figures/aa_composition.png", width: 90%),
  caption: [Amino acid composition of signal peptides compared with the Swiss-Prot background.],
) <fig:comp>

*Cleavage site.* The sequence logo around the cleavage site (@fig:logo) shows the expected pattern: small residues (Ala, Gly, Ser) at position $-1$ and Ala or Val at $-3$, with little information after the cut. This is the basis of the $(-3, -1)$ rule. The same positions are conserved in the training and benchmark sets.

#figure(
  placement: none,
  image("figures/logo_train_benchmark.png", width: 80%),
  caption: [Sequence logos of the cleavage site ($-13$ to $+2$) for the training (n = 881) and benchmark (n = 220) sets. One training window was removed because it contained a non-standard residue.],
) <fig:logo>


== Von Heijne method

The von Heijne method scores how closely a sequence matches the cleavage-site context of known SPs. Let $w = (w_(-13), dots, w_(-1), w_1, w_2)$ be a window of $L = 15$ residues around the cleavage site, where $-1$ is the last residue of the SP. From the $N$ positive training windows we count, for each amino acid $a$ and position $i$, the number $n_(a,i)$ of occurrences. With a pseudocount of 1, the position-specific probability matrix (PSPM) is

$ M_(a,i) = (n_(a,i) + 1) / (N + 20), $

and the position-specific weight matrix (PSWM) is the log-odds against the Swiss-Prot background frequency $b_a$:

$ W_(a,i) = ln(M_(a,i) / b_a). $

A window is scored by summing the weights of its residues, $S(w) = sum_i W_(w_i, i)$. For a full protein $x$ the window is slid over the first 90 residues and the best score is taken:

$ S(x) = max_(j) S(x_(j), dots, x_(j+14)). $

The protein is predicted to carry an SP if $S(x) >= theta$. The position of the best window also gives the predicted cleavage site. The threshold $theta$ is chosen as the value maximizing the F1 score on the precision-recall curve of a validation set, never on the test set. Windows that were truncated or contained non-standard residues (X, U) were discarded when building the matrix.


== SVM and feature selection

*Support vector machine.* Given training vectors $bold(x)_i$ with labels $y_i in {-1, +1}$ (SP or not), the soft-margin SVM finds the hyperplane that separates the two classes with the widest margin, while allowing some errors $xi_i$:

$ min_(bold(w), b, xi) 1/2 norm(bold(w))^2 + C sum_(i=1)^N xi_i quad "s.t." quad y_i (bold(w)^T phi(bold(x)_i) + b) >= 1 - xi_i, quad xi_i >= 0. $

The penalty $C$ controls the trade-off between a wide margin and few training errors. A protein is predicted as SP if the decision function $f(bold(x)) = sum_i alpha_i y_i K(bold(x)_i, bold(x)) + b$ is positive, where $K$ is the radial basis function kernel

$ K(bold(x), bold(x)') = exp(-gamma norm(bold(x) - bold(x)')^2), $

and $gamma$ sets its width. No class weights were used. Hyperparameters were selected by MCC rather than accuracy, so the selection is not driven by the majority class.

*Feature selection.* Features were ranked with a random forest of $T = 500$ trees, each grown on a bootstrap sample. At every node $t$ the split is chosen to reduce the Gini impurity $G(t) = 1 - sum_c p_(c,t)^2$, where $p_(c,t)$ is the fraction of class $c$ in the node. The importance of a feature is the total impurity decrease of the nodes that split on it, averaged over all trees. The $k$ features with the highest importance were kept and standardised (z-score) with the mean and standard deviation of the training data. The ranking, the scaler and the SVM were always fitted on training data only.


== Feature extraction

Each protein was described by 51 features in ten groups (@tab:features), all computed from the N-terminus, so that the SVM does not need to locate the cleavage site. Non-standard residues were skipped in the composition and profile features and counted as 0 in the hydrophobic moment and the autocorrelation. We write $n = 22$ for the median SP length of the training set.

#[
  #show figure.where(kind: table): set block(breakable: true)
  #figure(
    placement: none,
    table(
      columns: (auto, auto, auto, 1fr),
      align: (left, right, left, left),
      table.header[*Group*][*\#*][*Computed on*][*Features*],
      [Composition], [20], [first $n$], [Fraction of each amino acid],
      [Residue classes], [4], [first $n$], [Hydrophobic, small, charged, polar],
      [Hydrophobicity], [2], [first 40], [Profile maximum and mean],
      [Hydrophobic peak], [4], [first 40], [Peak position, maxima in 1-20 and 21-40, longest run],
      [Charge], [3], [1-5, first 40], [Net charge, profile maximum and mean],
      [Regions], [6], [n-, h-, c-region], [Net charge and hydrophobicity],
      [Helix and sheet], [4], [first 40], [Propensity maximum and mean],
      [Hydrophobic moment], [2], [first 40], [Maximum and mean],
      [Autocorrelation], [5], [first 30], [Hydrophobicity, lags 1 to 5],
      [von Heijne], [1], [first 90], [Best cleavage-site score],
    ),
    caption: [Feature groups used by the SVM (51 features in total) and the part of the sequence each one is computed on.],
  ) <tab:features>
]

*Composition.* The composition features are the fractions of the 20 amino acids in the first $n$ residues. The four residue classes are hydrophobic (AVLIMFWC), small (AGSTCPV), charged (DEKR) and polar (NQSTYH); each feature is the fraction of residues in the class. The classes overlap, since some residues (e.g. V, C, S, T) belong to two of them.

*Profiles.* A profile gives each residue a number and smooths it with a sliding window of 5 residues centred on each of the first 40 positions (the window is shorter at the start of the sequence). We used the Kyte-Doolittle hydrophobicity scale @Kyte82, a charge scale (+1 for K and R, $-1$ for D and E, 0 otherwise) and the Chou-Fasman propensities for helix and sheet @Chou78. For each profile we keep the maximum and the mean. For the charge we also use the net charge of residues 1-5.

*Hydrophobic peak.* Four further features describe the hydrophobicity profile: the position of its maximum (counted from 0), its maximum in residues 1-20 and in residues 21-40, and the longest run of consecutive positions above 1.6. This value is the threshold proposed by Kyte and Doolittle for a window of 19 residues @Kyte82. We use it with a window of 5 as a simple approximation.

*Regions.* The n-, h- and c-regions of the SP are approximated as residues 1-5, 6 to $n-3$ and $n-4$ to $n+2$. For each region we use its net charge and its mean hydrophobicity. The net charge of residues 1-5 is therefore also the n-region charge, so two of the 51 columns are identical.

*Hydrophobic moment and autocorrelation.* The hydrophobic moment @Eisenberg82 measures how strongly the hydrophobic residues of a stretch lie on one side of an $alpha$-helix, where the residues turn by $100°$ per position. We computed it with the Kyte-Doolittle values on windows of 11 residues over the first 40 residues, divided by the window length, and used its maximum and mean. The autocorrelation at lag $d = 1, dots, 5$ is the average product of the standardised hydrophobicity of residues $d$ positions apart over the first 30 residues, standardised with the mean and standard deviation of the 20 Kyte-Doolittle values. It is high when neighbouring residues have similar hydrophobicity, as in a hydrophobic block.

*Von Heijne score.* The last feature is the score $S(x)$ of the von Heijne method, computed on the first 90 residues with a matrix built only from the training proteins of the current run.


== Cross-validation

All evaluations use the five training folds defined during preprocessing, so both methods are compared on identical splits. Results are reported as mean $plus.minus$ standard error over the five folds.

*Von Heijne.* In each of the five runs one fold was used for testing, the next for validation and the other three to build the matrix. The threshold $theta$ was chosen on the validation fold and applied once to the test fold.

*SVM (nested cross-validation).* In the outer loop, each fold served once as the test set. In the inner loop, the remaining four folds were rotated as training and validation sets to tune the hyperparameters: the number of features $k in \{ 0.25 D, 0.5 D, D \}$ with $D = 51$, the penalty $C in \{ 1, 4, 16 \}$ and $gamma = g slash k$ with $g in \{ 0.5, 1, 2 \}$. The combination with the highest mean validation MCC was selected, and the model was refitted on the four outer-training folds and scored once on the test fold. The feature extraction, the von Heijne matrix, the feature ranking and the scaler were rebuilt from the training part of every split, so no information from validation or test proteins reached the model.


== Final models

The final von Heijne matrix was built on the whole training set. Its threshold was set by building a matrix on four folds and maximising F1 on the fifth ($theta = 6.02$). For the SVM, the hyperparameters were selected by the same inner loop on the whole training set ($k = 51$, $C = 1$, $gamma = 1 slash 51$) and the final model was fitted on the whole training set. Both final models were applied once to the benchmark set.

To understand the errors, we computed the false-positive rate on all negatives and on the negatives with a TM helix in the first 90 residues. We also analysed the missed SPs: the sequence logos of the cleavage-site context of detected and missed SPs for the von Heijne method (Supplementary Fig. S1), and the median feature values of detected and missed SPs for the SVM (Supplementary Fig. S2).


== Scoring metrics

Both methods were evaluated with the same metrics, computed from the confusion matrix (TP, TN, FP, FN) with SP as the positive class:

$
"ACC" &= ("TP" + "TN") / ("TP" + "TN" + "FP" + "FN") \
"Sen" &= "TP" / ("TP" + "FN") \
"PPV" &= "TP" / ("TP" + "FP") \
"F1" &= (2 dot "PPV" dot "Sen") / ("PPV" + "Sen") \
"MCC" &= ("TP" dot "TN" - "FP" dot "FN") / sqrt(("TP" + "FP") ("TP" + "FN") ("TN" + "FP") ("TN" + "FN"))
$

The Matthews correlation coefficient (MCC) is the main metric, as it stays informative with about 11% positives. On the benchmark we also report the specificity $"Spec" = "TN" slash ("TN" + "FP")$ and the false-positive rate $"FPR" = "FP" slash ("FP" + "TN")$, computed over all negatives and over the TM negatives only. For the cross-validation, the standard error is $"SE" = s slash sqrt(5)$, where $s$ is the standard deviation of the metric over the five folds.


= Results

== Cross-validation results

@tab:cv-vh and @tab:cv-svm report the five-fold results of the two methods. The SVM is better in every metric: its mean MCC is 0.902 against 0.670 for the von Heijne method, and both sensitivity (0.900 against 0.707) and precision (0.925 against 0.705) are higher. The SVM is also more stable across folds. The sensitivity of the von Heijne method ranges from 0.619 to 0.784, while that of the SVM stays between 0.893 and 0.909. The inner loop selected all 51 features ($k = 51$) in every fold, with $C = 4$ in four folds and $C = 1$ in fold 4.

#figure(
  placement: none,
  table(
    columns: 6,
    align: (left, right, right, right, right, right),
    table.header[*Fold*][*MCC*][*PPV*][*Sen*][*F1*][*ACC*],
    [0], [0.689], [0.670], [0.784], [0.723], [0.935],
    [1], [0.665], [0.707], [0.695], [0.701], [0.936],
    [2], [0.718], [0.779], [0.718], [0.747], [0.947],
    [3], [0.662], [0.679], [0.722], [0.700], [0.933],
    [4], [0.614], [0.690], [0.619], [0.653], [0.929],
    [*Mean ± SE*], [*0.670 ± 0.017*], [*0.705 ± 0.020*], [*0.707 ± 0.027*], [*0.705 ± 0.016*], [*0.936 ± 0.003*],
  ),
  caption: [Cross-validation results of the von Heijne method (test folds).],
) <tab:cv-vh>

#figure(
  placement: none,
  table(
    columns: 6,
    align: (left, right, right, right, right, right),
    table.header[*Fold*][*MCC*][*PPV*][*Sen*][*F1*][*ACC*],
    [0], [0.912], [0.946], [0.898], [0.921], [0.983],
    [1], [0.882], [0.898], [0.893], [0.895], [0.977],
    [2], [0.922], [0.958], [0.904], [0.930], [0.985],
    [3], [0.895], [0.904], [0.909], [0.907], [0.980],
    [4], [0.897], [0.919], [0.898], [0.908], [0.980],
    [*Mean ± SE*], [*0.902 ± 0.007*], [*0.925 ± 0.012*], [*0.900 ± 0.003*], [*0.912 ± 0.006*], [*0.981 ± 0.001*],
  ),
  caption: [Nested cross-validation results of the SVM (outer test folds).],
) <tab:cv-svm>


== Benchmark results

On the held-out benchmark set (@tab:bench) the ranking is the same as in cross-validation, and the values are close to the cross-validation means (MCC 0.662 against 0.670 for von Heijne, and 0.887 against 0.902 for the SVM). This suggests that the models did not overfit the training folds. The SVM detects 195 of 220 SPs (the von Heijne method 171) and produces 19 false positives (99).

#figure(
  placement: none,
  table(
    columns: 7,
    align: (left, right, right, right, right, right, right),
    table.header[*Method*][*MCC*][*PPV*][*Sen*][*F1*][*ACC*][*Spec*],
    [von Heijne], [0.662], [0.633], [0.777], [0.698], [0.927], [0.946],
    [SVM], [0.887], [0.911], [0.886], [0.899], [0.978], [0.990],
  ),
  caption: [Performance of the final models on the benchmark set (220 SPs, 1,818 negatives).],
) <tab:bench>


== Analysis of false positives and false negatives

*False positives and TM proteins.* @tab:fpr shows that TM proteins are the main source of false alarms for both methods. The von Heijne method wrongly detects an SP in one in four TM negatives (25.1%) and the SVM in about one in twelve (8.2%). The TM negatives are only 10% of the negatives, yet they account for 46 of the 99 false positives of the von Heijne method and for 15 of the 19 false positives of the SVM. The SVM therefore reduces the false-positive rate on all proteins fivefold (from 5.4% to 1.0%), but its remaining errors are concentrated on the hard negatives.

#figure(
  placement: none,
  table(
    columns: 3,
    align: (left, right, right),
    table.header[*False-positive rate*][*von Heijne*][*SVM*],
    [All negatives], [0.054 (99/1,818)], [0.010 (19/1,818)],
    [TM negatives], [0.251 (46/183)], [0.082 (15/183)],
  ),
  caption: [False-positive rates on the benchmark set.],
) <tab:fpr>

*False negatives.* The sequence logos of the cleavage-site context (Supplementary Fig. S1) show that the 49 SPs missed by the von Heijne method are much less conserved than the 171 detected ones. The difference is largest at positions $-13$ to $-6$: the detected SPs have a hydrophobic core dominated by leucine, with alanine and valine, while the missed ones have a weak and mixed hydrophobic signal. In addition, valine replaces alanine as the most frequent residue at $-3$, and alanine at $-1$ is less dominant. These SPs lack the typical hydrophobic stretch and the A-x-A motif rewarded by the matrix, so their best window scores below the threshold.

For the SVM, the 25 missed SPs differ from the 195 detected ones mainly in the hydrophobic region (Supplementary Fig. S2). The median h-region hydrophobicity is 1.04 against 1.94, the longest hydrophobic stretch is 6 against 9 residues, the leucine fraction is 0.14 against 0.23, and the von Heijne score is 5.11 against 8.07. The hydrophobic peak also lies later in the sequence (median position 20 against 10) and the SPs are longer (26 against 22 residues). The net charge of the n-region is the same (median 1) in both groups, so it does not explain the errors.


= Discussion

The SVM clearly outperforms the von Heijne baseline, with an MCC of 0.887 against 0.662 on the benchmark. The baseline looks only at the 15 residues around the cleavage site, while the SVM also uses the charge, hydrophobicity and composition of the whole N-terminal region. Part of this gain is shared with the baseline, because the best von Heijne score is itself one of the SVM features, so the two models are not fully independent. The fact that all 51 features were selected suggests that no single group is sufficient and that the groups are complementary.

Both methods fail in a similar way. SPs that lack a typical hydrophobic core, or whose hydrophobic peak is shifted, are missed, and N-terminal TM helices are mistaken for SPs. The latter remains the main weakness, since a hydrophobic helix at the N-terminus is by construction similar to an h-region. The benchmark contains only 220 SPs and 183 TM negatives, so the rates for these groups have a wide uncertainty. Moreover, the dataset contains only eukaryotic proteins with experimentally verified SPs and does not distinguish between SP types.


= Conclusions

We compared a von Heijne weight matrix and an SVM with random-forest feature selection for signal-peptide prediction, using a non-redundant eukaryotic dataset, the same cross-validation folds and a held-out benchmark. The SVM reached an MCC of 0.902 $plus.minus$ 0.007 in nested cross-validation and 0.887 on the benchmark, against 0.670 $plus.minus$ 0.017 and 0.662 for the baseline, and it reduced the false-positive rate on TM proteins from 25.1% to 8.2%. The remaining errors are mostly TM proteins and SPs with an atypical hydrophobic region. Possible improvements are features that explicitly separate SPs from TM helices, such as a score for the length and position of the hydrophobic stretch, and representations from protein language models.


#bibliography("refs.bib")
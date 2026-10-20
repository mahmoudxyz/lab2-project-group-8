
# Signal Peptide Prediction

![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-SVM-F7931E?logo=scikitlearn&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-storage-FFF000?logo=duckdb&logoColor=black)
![best MCC](https://img.shields.io/badge/best%20MCC-0.90-2E8B57)
![Conventional Commits](https://img.shields.io/badge/commits-conventional-FE5196?logo=conventionalcommits&logoColor=white)

Predicting whether a protein carries a **signal peptide**, from a von Heijne baseline to SVMs on handcrafted sequence features.

## Contents

- [Aim](#aim)
- [Data](#data)
- [Von Heijne baseline](#von-heijne-5-fold-cross-validation)
- [SVM predictor](#svm-predictor)
- [Git conventions](#git-conventions)

## Aim

Build and evaluate a classifier (von Heijne baseline + SVM) that predicts, from a
protein sequence, whether it has a signal peptide (positive) or not (negative).

## Data
Retrieved from UniProt (reviewed, eukaryotic, non-fragment, length >= 40):
- **Positive:** experimentally verified signal peptide, with a known cleavage site.
- **Negative:** no signal peptide, with experimental subcellular localization.

Each set is saved as a TSV (metadata) and a FASTA (sequences).

### Dataset Clustering Summary

*Clustered using MMseqs2 connected components (≥30% identity, ≥40% coverage).*

| Set | Raw Sequences | Non-Redundant Clusters | 
| :--- | :---: | :---: | 
| **Positive** | 2,961 | 1,102 | 
| **Negative** | 20,974 | 9,084 | 

### TM helix Summary

How many have a TM helix in the first 90 residues (count by DuckDB)

| Set | Raw (-) Sequences | Non-Redundant (-) Clusters | 
| :--- | :---: | :---: | 
| **True** | 2531 | 930 | 
| **False** | 18443 | 8154 | 

### Stratified 80/20 split

| Split     | Label | Count |
|-----------|-------|-------|
| benchmark | 0     | 1818  |
| benchmark | 1     | 220   |
| train     | 0     | 7266  |
| train     | 1     | 882   |

### Fold Distribution and Positive-Class Ratio

| Fold | Samples | Positive (%) |
|------|---------|--------------|
| 0    | 1,630   | 10.8%        |
| 1    | 1,630   | 10.9%        |
| 2    | 1,630   | 10.9%        |
| 3    | 1,629   | 10.8%        |
| 4    | 1,629   | 10.8%        |


## Von Heijne: 5-fold cross-validation

A position-specific weight matrix (window −13 to +2 around the cleavage site, SwissProt background) is trained on 3 folds, the threshold θ is chosen on the validation fold (max F1), and performance is measured on the test fold. Each fold serves as the test set once.

**Metrics per test fold:**

| Fold | ACC | Sen | PPV | F1 | MCC | θ |
|---|---|---|---|---|---|---|
| 0 | 0.935 | 0.784 | 0.670 | 0.723 | 0.689 | 6.151 |
| 1 | 0.936 | 0.695 | 0.707 | 0.701 | 0.665 | 6.429 |
| 2 | 0.947 | 0.718 | 0.779 | 0.747 | 0.718 | 6.788 |
| 3 | 0.933 | 0.722 | 0.679 | 0.700 | 0.662 | 6.230 |
| 4 | 0.929 | 0.619 | 0.690 | 0.653 | 0.614 | 6.554 |
| **Mean ± SE** | **0.936 ± 0.003** | **0.707 ± 0.027** | **0.705 ± 0.020** | **0.705 ± 0.016** | **0.670 ± 0.017** | **6.430 ± 0.114** |

**Confusion matrix per test fold:**

| Fold | TP | FN | FP | TN |
|---|---|---|---|---|
| 0 | 138 | 38 | 68 | 1386 |
| 1 | 123 | 54 | 51 | 1402 |
| 2 | 127 | 50 | 36 | 1417 |
| 3 | 127 | 49 | 60 | 1393 |
| 4 | 109 | 67 | 49 | 1404 |
| **Total** | **624** | **258** | **264** | **7002** |

The detector finds ~71% of signal peptides and rejects ~96% of non-secretory proteins. Accuracy is inflated by class imbalance (~11% positives), so F1 and MCC are the more informative metrics.


**Confusion matrix (5 test folds summed):**

| | Predicted SP | Predicted no SP |
|---|---|---|
| **Real SP** | 624 | 258 |
| **Real no SP** | 264 | 7002 |


## SVM predictor

Each protein is turned into one fixed-length feature vector, ranked by a Random Forest, reduced to the top-k, standardised, and classified with an RBF SVM. Model selection (k, C, gamma) runs in an inner 4-fold loop; performance is measured by nested cross-validation on the same five predefined folds, with the signal peptide as the positive class. See `docs/SVM.md` for details.

**5-fold nested cross-validation: RBF kernel (mean ± SE):**

| Feature set | D | MCC | PPV | Sen | F1 | ACC |
|---|---|---|---|---|---|---|
| von Heijne (PSWM baseline) | — | 0.670 ± 0.017 | 0.705 ± 0.020 | 0.708 ± 0.027 | 0.705 ± 0.016 | 0.936 ± 0.003 |
| core (composition + hydrophobicity) | 22 | 0.787 ± 0.005 | 0.819 ± 0.005 | 0.800 ± 0.010 | 0.810 ± 0.005 | 0.959 ± 0.001 |
| core + charge | 25 | 0.810 ± 0.004 | 0.839 ± 0.005 | 0.822 ± 0.007 | 0.830 ± 0.004 | 0.964 ± 0.001 |
| core + positional | 26 | 0.844 ± 0.008 | 0.869 ± 0.009 | 0.851 ± 0.010 | 0.860 ± 0.007 | 0.970 ± 0.002 |
| core + regions | 28 | 0.847 ± 0.006 | 0.877 ± 0.007 | 0.850 ± 0.011 | 0.863 ± 0.005 | 0.971 ± 0.001 |
| core + hydro moment | 24 | 0.790 ± 0.010 | 0.815 ± 0.007 | 0.812 ± 0.015 | 0.813 ± 0.009 | 0.960 ± 0.002 |
| core + autocorrelation | 27 | 0.836 ± 0.009 | 0.844 ± 0.009 | 0.864 ± 0.011 | 0.854 ± 0.008 | 0.968 ± 0.002 |
| core + new (regions + moment + autocorr) | 35 | 0.873 ± 0.008 | 0.887 ± 0.011 | 0.887 ± 0.008 | 0.887 ± 0.007 | 0.975 ± 0.002 |
| all handcrafted groups | 51 | 0.903 ± 0.006 | 0.929 ± 0.010 | 0.898 ± 0.008 | 0.913 ± 0.005 | 0.981 ± 0.001 |

All rows use the RBF kernel with the default decision threshold (sign of the decision function).

![Per-fold MCC as handcrafted features are added](./final-report/fig_method_comparison.png)


## Git Conventions 

The [Conventional Commits specification](https://www.conventionalcommits.org/en/v1.0.0/) is inspired by, and based heavily on, the Angular Commit Guidelines.

The whole team is strictly stick to use them.
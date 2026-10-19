
# Signal Peptide Prediction

![Python](https://img.shields.io/badge/Python-3.10+-blue)
![DuckDB](https://img.shields.io/badge/DuckDB-analytics-yellow)
![scikit-learn](https://img.shields.io/badge/scikit--learn-SVM-orange)
![Conventional Commits](https://img.shields.io/badge/commits-conventional-fe5196?logo=conventionalcommits&logoColor=white)
![status](https://img.shields.io/badge/status-WIP-lightgrey)

Binary classification of proteins by whether they carry a **signal peptide**.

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


## Git Conventions 

The [Conventional Commits specification](https://www.conventionalcommits.org/en/v1.0.0/) is inspired by, and based heavily on, the Angular Commit Guidelines.

The whole team is strictly stick to use them.
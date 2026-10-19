
# Signal Peptide Prediction

![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-SVM-F7931E?logo=scikitlearn&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-storage-FFF000?logo=duckdb&logoColor=black)
![ESM-2](https://img.shields.io/badge/ESM--2-embeddings-EE4C2C?logo=pytorch&logoColor=white)
![best MCC](https://img.shields.io/badge/best%20MCC-0.95-2E8B57)
![Conventional Commits](https://img.shields.io/badge/commits-conventional-FE5196?logo=conventionalcommits&logoColor=white)

Predicting whether a protein carries a **signal peptide**, from a von Heijne baseline to SVMs on handcrafted and ESM-2 features.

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

**5-fold nested cross-validation (mean ± SE):**

| Method | MCC | PPV | Sen | F1 | ACC |
|---|---|---|---|---|---|
| von Heijne (PSWM baseline) | 0.670 ± 0.017 | 0.705 ± 0.020 | 0.708 ± 0.027 | 0.705 ± 0.016 | 0.936 ± 0.003 |
| SVM, composition + hydrophobicity (D=22) | 0.784 ± 0.006 | 0.817 ± 0.005 | 0.797 ± 0.010 | 0.807 ± 0.006 | 0.959 ± 0.001 |
| SVM, handcrafted features (D=35) | 0.872 ± 0.008 | 0.887 ± 0.010 | 0.886 ± 0.007 | 0.886 ± 0.007 | 0.975 ± 0.002 |
| SVM, ESM-2 embeddings (D=320) | 0.949 ± 0.005 | 0.969 ± 0.010 | 0.940 ± 0.006 | 0.954 ± 0.004 | 0.990 ± 0.001 |
| SVM, handcrafted + ESM-2 (D=342) | 0.944 ± 0.006 | 0.963 ± 0.008 | 0.938 ± 0.009 | 0.950 ± 0.005 | 0.989 ± 0.001 |

![Per-fold MCC across methods](./final-report/fig_method_comparison.png)

The handcrafted features (composition, hydrophobicity, charge, tripartite regions, hydrophobic moment, autocorrelation) roughly double the von Heijne MCC. ESM-2 embeddings do best on their own; adding the handcrafted features on top gives no further gain, so the embeddings already capture that signal. A linear-kernel SVM on the handcrafted features reaches 0.777 ± 0.004, close to the RBF, so most of the gain is from the features rather than the kernel.

Notes: ESM-2 was pretrained on UniProt, which likely includes these sequences (not their labels), so that number is optimistic for genuinely novel proteins. The benchmark set is left untouched.


## Git Conventions 

The [Conventional Commits specification](https://www.conventionalcommits.org/en/v1.0.0/) is inspired by, and based heavily on, the Angular Commit Guidelines.

The whole team is strictly stick to use them.
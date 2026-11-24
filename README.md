
# Signal Peptide Prediction

![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-SVM-F7931E?logo=scikitlearn&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-storage-FFF000?logo=duckdb&logoColor=black)
![best MCC](https://img.shields.io/badge/best%20MCC-0.90-2E8B57)
![Conventional Commits](https://img.shields.io/badge/commits-conventional-FE5196?logo=conventionalcommits&logoColor=white)

Predicting whether a protein carries a **signal peptide**, from a von Heijne baseline to an RBF SVM on handcrafted sequence features.

**Result:** the SVM reaches **MCC 0.90** in nested cross-validation and **0.89** on the held-out benchmark, versus **0.67** for the von Heijne baseline.

## Contents

- [Aim](#aim)
- [Code](##code)
- [Data](##data)
- [Supplementary Data](supplementary-data/README.md)
- [Von Heijne baseline](#von-heijne-baseline)
- [SVM predictor](#svm-predictor)
- [Benchmark comparison](#benchmark-comparison)
- [Git conventions](#git-conventions)

## Aim

Build and evaluate a classifier (von Heijne baseline + SVM) that predicts, from a
protein sequence, whether it carries a signal peptide (positive) or not (negative).

## Code

### Notebooks

The analysis is in the notebooks, which are meant to be run in order. See the [notebooks README](notebooks/README.md) for details.

1. [Data collection](notebooks/01_data_collection.ipynb): retrieve positive and negative sequences from UniProtKB/Swiss-Prot.
2. [Preprocessing](notebooks/02_train_benchmark_split.ipynb): remove redundancy and split into training and benchmark sets.
3. [Statistics and visualization](notebooks/03_statistics_visualization.ipynb): summary statistics and plots of the dataset.
4. [von Heijne method](notebooks/04_von_heijne.ipynb): weight-matrix baseline.
5. [Support vector machine](notebooks/05_svm.ipynb): feature extraction, feature selection and SVM.

### Scripts

The `src/` folder has two small helper scripts, described in the [src README](src/README.md). They only keep the notebooks shorter. The methods themselves are written in the notebooks, and the results do not depend on the scripts.

- [`protein_db.py`](src/protein_db.py): loads the datasets into DuckDB and runs queries on them.
- [`von_heijne.py`](src/von_heijne.py): computes the von Heijne score of a sequence.


## Data

Retrieved from UniProt (reviewed, eukaryotic, non-fragment, length ≥ 40):

- **Positive:** experimentally verified signal peptide, with a known cleavage site.
- **Negative:** no signal peptide, with experimental subcellular localization.

Each set is saved as a TSV (metadata) and a FASTA (sequences).

### Clustering

*MMseqs2 connected components (≥30% identity, ≥40% coverage).*

| Set | Raw sequences | Non-redundant clusters |
| :--- | :---: | :---: |
| **Positive** | 2,961 | 1,102 |
| **Negative** | 20,974 | 9,084 |

### TM helices in negatives

Negatives with a TM helix in the first 90 residues (counted in DuckDB):

| Set | Raw (−) sequences | Non-redundant (−) clusters |
| :--- | :---: | :---: |
| **True** | 2,531 | 930 |
| **False** | 18,443 | 8,154 |

### Train / benchmark split

Stratified 80/20:

| Split | Label | Count |
|---|---|---|
| benchmark | 0 | 1,818 |
| benchmark | 1 | 220 |
| train | 0 | 7,266 |
| train | 1 | 882 |

### Cross-validation folds

| Fold | Samples | Positive (%) |
|---|---|---|
| 0 | 1,630 | 10.8% |
| 1 | 1,630 | 10.9% |
| 2 | 1,630 | 10.9% |
| 3 | 1,629 | 10.8% |
| 4 | 1,629 | 10.8% |

## Von Heijne baseline

A position-specific weight matrix (window −13 to +2 around the cleavage site, SwissProt
background) is trained on 3 folds; the threshold θ is chosen on the validation fold
(max F1) and scored on the test fold. Each fold serves as the test set once.

**5-fold cross-validation (per test fold):**

| Fold | ACC | Sen | PPV | F1 | MCC | θ |
|---|---|---|---|---|---|---|
| 0 | 0.935 | 0.784 | 0.670 | 0.723 | 0.689 | 6.151 |
| 1 | 0.936 | 0.695 | 0.707 | 0.701 | 0.665 | 6.429 |
| 2 | 0.947 | 0.718 | 0.779 | 0.747 | 0.718 | 6.788 |
| 3 | 0.933 | 0.722 | 0.679 | 0.700 | 0.662 | 6.230 |
| 4 | 0.929 | 0.619 | 0.690 | 0.653 | 0.614 | 6.554 |
| **Mean ± SE** | **0.936 ± 0.003** | **0.707 ± 0.027** | **0.705 ± 0.020** | **0.705 ± 0.016** | **0.670 ± 0.017** | **6.430 ± 0.114** |

**Confusion matrix (5 test folds summed):**

| | Predicted SP | Predicted no SP |
|---|---|---|
| **Real SP** | 624 | 258 |
| **Real no SP** | 264 | 7002 |

The detector finds ~71% of signal peptides and rejects ~96% of non-secretory proteins.
Accuracy is inflated by class imbalance (~11% positives), so F1 and MCC are the more
informative metrics.



## SVM predictor

Each protein is turned into one fixed-length feature vector, ranked by a Random Forest,
reduced to the top-k, standardised, and classified with an RBF SVM. Model selection
(k, C, γ) runs in an inner 4-fold loop; performance is measured by nested cross-validation
on the same five predefined folds, with the signal peptide as the positive class.

**5-fold nested cross-validation (mean ± SE):**

| MCC | PPV | Sen | F1 | ACC |
|---|---|---|---|---|
| 0.902 ± 0.007 | 0.925 ± 0.012 | 0.900 ± 0.003 | 0.912 ± 0.006 | 0.981 ± 0.001 |

All handcrafted features (D = 51), RBF kernel, default decision threshold (sign of the
decision function).

## Benchmark comparison

Both models are trained on the full training set and evaluated once on the untouched
benchmark set (1,818 negatives, 220 signal peptides).

| Metric | von Heijne | SVM |
|---|---|---|
| MCC | 0.662 | 0.887 |
| PPV | 0.633 | 0.911 |
| Sen | 0.777 | 0.886 |
| F1 | 0.698 | 0.899 |
| ACC | 0.927 | 0.978 |
| Spec | 0.946 | 0.990 |
| FP rate (all negatives) | 0.054 | 0.010 |
| FP rate (TM negatives) | 0.251 | 0.082 |

The SVM improves every metric over the baseline and cuts the false-positive rate on
transmembrane proteins (the hardest negatives) from 0.25 to 0.08.



## Error analysis (benchmark)

### False positives and transmembrane proteins

| Method     | FP rate, all negatives | FP rate, TM negatives |
|------------|------------------------|-----------------------|
| von Heijne | 99 / 1818 = 0.054      | 46 / 183 = 0.251      |
| SVM        | 19 / 1818 = 0.010      | 15 / 183 = 0.082      |

### False negatives: SVM

Median feature values, true positives (TP, n = 195) vs false negatives (FN, n = 25).

| Feature                                                   | TP   | FN   |
|-----------------------------------------------------------|------|------|
| Signal-peptide length (residues)                          | 22   | 26   |
| Position of the hydrophobic peak (residue)                | 10   | 20   |
| Maximum hydrophobicity (first 40 residues)                | 3.50 | 2.72 |
| Mean hydrophobicity of the h-region (residues 6-19)       | 1.94 | 1.04 |
| Longest hydrophobic stretch (positions above 1.6)         | 9    | 6    |
| Net charge of the n-region (residues 1-5)                 | 1    | 1    |
| Best von Heijne cleavage-site score                       | 8.07 | 5.11 |
| Leucine fraction (first 22 residues)                      | 0.23 | 0.14 |

![SVM: true positives vs false negatives](supplementary-data/svm-tpvsfn.png)

**Cleavage-site sequence logo (benchmark):**

The hydrophobic h-region and the small residues at −3 and −1 (the von Heijne motif) are
clear in the true positives and much weaker in the false negatives.

![Cleavage-site logo: true positives vs false negatives](supplementary-data/fig_vh_logo_tp_vs_fn.png)

## Git conventions

We follow the [Conventional Commits specification](https://www.conventionalcommits.org/en/v1.0.0/),
based on the Angular commit guidelines. The whole team uses them.

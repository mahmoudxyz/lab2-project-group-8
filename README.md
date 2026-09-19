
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

## Git Conventions 

The [Conventional Commits specification](https://www.conventionalcommits.org/en/v1.0.0/) is inspired by, and based heavily on, the Angular Commit Guidelines.

The whole team is strictly stick to use them.
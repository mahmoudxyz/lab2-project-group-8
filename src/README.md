# Helper Scripts

This folder contains two small utilities used by the notebooks. They handle a few repetitive tasks, while the analysis methods and results remain in the notebooks.

- [`protein_db.py`](protein_db.py): loads the signal-peptide datasets into DuckDB and provides simple ways to query them.
- [`von_heijne.py`](von_heijne.py): calculates the von Heijne score for a protein sequence.

## ProteinDB

`ProteinDB` provides a convenient way to load and inspect the protein datasets without writing SQL for every query.

### Setup

```python
from src import protein_db

db = protein_db.ProteinDB("../analysis.duckdb", table="proteins")
db.build()  # Build or rebuild the table
```

The default input files are expected under `data/`. Alternative TSV and FASTA paths can be passed to `build()`.

### Basic queries

```python
# Number of proteins
db.count()

# Retrieve the datasets
positives = db.positives().df()
negatives = db.negatives().df()

# Retrieve shared features without annotations
features = db.features().df()
```

The positive and negative queries retain their respective annotation columns (`cleavage_site` and `tm_within_90`). The `features()` query returns the shared columns.

### Filtering and selecting

Queries can be filtered and modified before retrieving the results:

```python
df = (
    db.all()
    .where("kingdom = 'Metazoa'")
    .where("length > 300")
    .select("accession, kingdom, length")
    .limit(10)
    .df()
)
```

Each query operation returns a new query, so conditions can be chained. The query is executed when a terminal method such as `.df()`, `.count()`, `.first()`, or `.to_fasta()` is called.

Common shortcuts are also available:

```python
db.by_accession("O00300").first()
db.by_kingdom("Metazoa").df()
db.by_length(40, 300).count()
```

For queries involving aggregates or other SQL operations, `db.sql()` returns the result as a pandas DataFrame:

```python
df = db.sql(f"""
    SELECT kingdom, count(*) AS n
    FROM {db.table}
    GROUP BY kingdom
    ORDER BY n DESC
""")
```

Each operation opens and closes its own DuckDB connection. The helper does not keep a connection open between calls.

## von Heijne Score

[`von_heijne.py`](von_heijne.py) implements a simple position-specific scoring model for signal-peptide cleavage regions.

The script provides functions to:

- Define amino-acid background frequencies (Swiss-Prot or uniform).
- Extract and validate windows around cleavage sites.
- Build a position-specific probability matrix (PSPM) from observed windows.
- Convert the PSPM into a position-specific weight matrix (PSWM) using log-odds scores.
- Score a window or scan the N-terminal region of a sequence for the highest-scoring site.

The functions are used in the notebooks to build and apply the scoring model.

### Usage

```python
from src import von_heijne

# Extract windows around known cleavage sites
windows = [
    von_heijne.window_from_sequence(seq, site)
    for seq, site in zip(sequences, cleavage_sites)
]
windows = [w for w in windows if w is not None]

# Build the scoring matrix
background = von_heijne.compute_background_frequencies()
pswm = von_heijne.build_pswm(windows, background)

# Scan a protein sequence
score, site = von_heijne.scan_sequence(sequence, pswm)
```

`score` is the highest window score, and `site` is its predicted cleavage position. If no valid window is found, the function returns `(-inf, None)`.
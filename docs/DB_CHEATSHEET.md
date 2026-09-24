# Cheatsheet: `ProteinDB` + DuckDB + pandas

How to query the protein datasets with our small abstraction (`../src/protein_db.py`),
move results into pandas, and get `X, y` for scikit-learn.

---

## 1. Setup

```python
from src import protein_db

db = protein_db.ProteinDB("../analysis.duckdb", table="proteins")  # or table="clustered"
db.build(
    positive=("data/raw/positive_sp_data.tsv", "data/raw/positive_sp_data.fasta"),
    negative=("data/raw/negative_sp_data.tsv", "data/raw/negative_sp_data.fasta"),
)
db.count()  # total rows (int)
```

`db` holds no open connection. Every call opens one, runs, and closes it, so two
notebooks never fight over the database lock.

---

## 2. The one idea: finders are lazy, terminals run

A **finder** (`all`, `positives`, ...) returns a **`Query`** (a plan, nothing runs yet).
You **chain** more conditions, then call a **terminal** to run it.

```python
db.all()                       # a Query, nothing fetched
db.all().df()                  # terminal -> pandas DataFrame
```

```
begin here > finder ──► chain (.where/.select/.limit/.order/.group_by/.by_*) 
then ──► terminal (.df/.count/.first/.to_fasta)
```

Nothing touches the database until a terminal is called.

---

## 3. Finders (entry points)

| Call | Meaning |
|------|---------|
| `db.all()` | every row |
| `db.positives()` | `label = 1` (has signal peptide), keeps `cleavage_site` |
| `db.negatives()` | `label = 0` (no signal peptide), keeps `tm_within_90` |
| `db.features()` | shared columns only (drops both annotations) |
| `db.by_accession("O00300")` | one accession |
| `db.by_kingdom("Metazoa")` | one kingdom |
| `db.by_length(40, 300)` | length range |

---

## 4. Chaining (customize the query)

Each returns a new `Query` Object, so you can keep chaining.

```python
(db.all()
   .where("kingdom = 'Metazoa' AND length > 300")   # any SQL condition, any fields
   .where("label = 0")                              # extra .where = AND
   .select("accession, kingdom, length")            # choose the columns you want
   .order("length")                                 # sort
   .limit(10)                                        # cap rows
   .df())                                            # run -> DataFrame
```

| Method | What it does |
|--------|--------------|
| `.where("condition")` | filter rows (any SQL condition over any columns); repeat to AND |
| `.select("a, b, c")` | pick which columns come back |
| `.order("col")` | sort |
| `.limit(n)` | first n rows |
| `.group_by("col", ...)` | group (used by `.count()`) |
| `.by_kingdom("X")` / `.by_length_between(a, b)` / `.by_accession("id")` | named shortcuts (no SQL) |

**Customizable fields:** `.where(...)` takes any condition (e.g.
`"organism LIKE 'Homo%'"`, `"cleavage_site < 25"`, `"kingdom IN ('Metazoa','Fungi')"`),
and `.select(...)` takes any comma-separated column list.

---

## 5. Terminals (run the query)

| Terminal | Returns |
|----------|---------|
| `.df()` | pandas DataFrame |
| `.count()` | total rows (int) — or a DataFrame of counts per group if `.group_by(...)` was used |
| `.first()` | the first row (pandas Series) or `None` |
| `.to_fasta()` | FASTA text (accession + sequence) |

```python
db.positives().by_kingdom("Metazoa").limit(5).df()
db.negatives().by_kingdom("Plants").count()                 # -> int
db.by_accession("O00300").first()                           # -> one row
print(db.positives().limit(2).to_fasta())                   # -> FASTA
```

---

## 6. Counting per group

```python
db.negatives().group_by("tm_within_90").count()      # TM counts, all negatives
db.all().group_by("split", "label").count()          # class balance per split
db.all().group_by("kingdom").count()                 # per kingdom
```

`group_by(...)` takes **column names only** (no SQL). It supports **counts**; for
averages/medians/joins/windows use raw SQL (next section).

---

## 7. Full SQL (anything the finders do not cover)

```python
db.sql(f"""
    SELECT kingdom, count(*) AS n, round(avg(length), 1) AS mean_len
    FROM {db.table}
    GROUP BY kingdom ORDER BY n DESC
""")     # -> DataFrame
```

Use `db.sql(...)` for group-by with real aggregates, window functions, joins, etc.
Reference the table as `{db.table}`.

---

## 8. Into pandas

Any `.df()` result is a normal pandas DataFrame — do whatever pandas does:

```python
df = db.all().df()
df.head()
df["length"].describe()
df.groupby("kingdom")["length"].median()
df[df.label == 1]["cleavage_site"].hist()
```

`.df()` is the bridge: DuckDB does the heavy filtering, pandas does row-wise work and plots.

---

## 9. `X, y` for scikit-learn (the SVM)

`label` is your target `y`. 
```python
train = db.all().where("split = 'train'").df()      # training rows
y = train["label"]                                  # 1 = positive, 0 = negative
# X = don't know yet what should be features yet
# 
# model.fit(X, y)
```

Rules that matter:
- **Keep `X` and `y` aligned** — build both from the same DataFrame; never sort one alone.
- **Select folds by column, not position:** `train[train.fold != k]` / `train[train.fold == k]`.
- Row order does **not** change an SVM (`SVC`) result; it is a convex fit.

---

## 10. Writing back (how `split` / `fold` get saved)

sklearn splits in pandas; persist the new column with `replace`:

```python
df = db.all().df()
df["split"] = ...                 # e.g. from train_test_split
db.replace(df)                    # rewrites db.table with df (same rows + new column)
```

`replace` overwrites the **table** (not the whole database) with the DataFrame you pass,
so include **all** rows and columns plus the new one. After this, `split` is queryable:
`db.all().where("split = 'train'")`.

---

## 11. Column reference

| Column | Meaning |
|--------|---------|
| `accession` | UniProt id (the key) |
| `label` | 1 = positive (has SP), 0 = negative |
| `organism`, `kingdom` | taxonomy (`kingdom` in Metazoa / Fungi / Plants / Other Eukaryota) |
| `length` | protein length |
| `cleavage_site` | SP cleavage position (positives only, else NULL) |
| `tm_within_90` | 1/0: TM helix in first 90 residues (negatives only, else NULL) |
| `sequence` | amino-acid sequence |
| `split` | `train` / `benchmark` (after the split step) |
| `fold` | 0-4 CV fold (training rows only; NULL for benchmark) |

Group or filter on a column only **after** it exists (`split` after the split cell,
`fold` after the CV cell).

---

## 12. Gotchas

- **Edited `protein_db.py`?** Restart the kernel (Python caches imports; `from src import` does not reload).
- **One writer at a time.** A build/replace holds the lock briefly; don't run two notebooks writing the same DB at the same instant.
- **DB row order is not guaranteed** — add `.order("accession")` if you need a fixed order.
- **`group_by().count()` counts rows** (`count(*)`), not non-null values of a column.

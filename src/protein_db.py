"""protein_db.py - load the signal-peptide datasets into DuckDB and query them.

Each call opens its own DuckDB connection and closes it,
no notebook needs a `with` block or `db.close()`.

Finders return pandas DataFrames. `query()` still lets DuckDB do the filtering /
projection before handing back pandas.

    from src import protein_db
    db = protein_db.ProteinDB("../analysis.duckdb")
    db.build()                                  # (re)build from the TSV/FASTA files
    db.count()
    db.positives()                              # -> DataFrame
    db.query(where="kingdom = 'Metazoa'", limit=5)
"""
import argparse

import duckdb
import pandas as pd

DEFAULT_DB = "analysis.duckdb"
DEFAULT_POSITIVE = ("data/positive_sp_data.tsv", "data/positive_sp_data.fasta")
DEFAULT_NEGATIVE = ("data/negative_sp_data.tsv", "data/negative_sp_data.fasta")


def read_fasta(path):
    """Return {accession: sequence}. Accepts wrapped or single-line FASTA."""
    seqs, acc, chunks = {}, None, []
    with open(path) as handle:
        for line in handle:
            line = line.strip()
            if line.startswith(">"):
                if acc:
                    seqs[acc] = "".join(chunks)
                acc, chunks = line[1:].split()[0], []
            elif line:
                chunks.append(line)
    if acc:
        seqs[acc] = "".join(chunks)
    return seqs


def _sql_str(value):
    """Quote a value as a SQL string literal (escapes single quotes)."""
    return "'" + str(value).replace("'", "''") + "'"


class ProteinDB:
    """Load the datasets into DuckDB and query them; every call is self-contained.

    positives()/negatives() keep only their own annotation column; features() drops
    both annotations.
    """

    SHARED = "accession, label, organism, kingdom, length, sequence"
    POS = "accession, label, organism, kingdom, length, cleavage_site, sequence"
    NEG = "accession, label, organism, kingdom, length, tm_within_90, sequence"

    def __init__(self, db_path=DEFAULT_DB, table="proteins"):
        self.db_path = str(db_path)
        self.table = table

    def __repr__(self):
        return f"ProteinDB({self.db_path!r}, table={self.table!r})"

    def _connect(self):
        # One config for every connection in the process (DuckDB requires this),
        return duckdb.connect(self.db_path)

    def build(self, positive=DEFAULT_POSITIVE, negative=DEFAULT_NEGATIVE):
        """(Re)build the table from the positive/negative (tsv, fasta) pairs."""
        pos_tsv, pos_fasta = positive
        neg_tsv, neg_fasta = negative

        seqs = {**read_fasta(pos_fasta), **read_fasta(neg_fasta)}
        seq_df = pd.DataFrame(seqs.items(), columns=["accession", "sequence"])
        con = self._connect()
        try:
            con.register("seq_df", seq_df)
            con.execute(f"DROP TABLE IF EXISTS {self.table}")
            con.execute(f"""
            CREATE TABLE {self.table} AS
            WITH base AS (
                SELECT accession, 1 AS label, organism, kingdom, length,
                       cleavage_site, NULL::INTEGER AS tm_within_90
                FROM read_csv({_sql_str(pos_tsv)}, delim='\t', header=false,
                     columns={{'accession':'VARCHAR','organism':'VARCHAR','kingdom':'VARCHAR',
                              'length':'INTEGER','cleavage_site':'INTEGER'}})
                UNION ALL
                SELECT accession, 0 AS label, organism, kingdom, length,
                       NULL::INTEGER AS cleavage_site,
                       CASE WHEN tm = 'true' THEN 1 ELSE 0 END AS tm_within_90
                FROM read_csv({_sql_str(neg_tsv)}, delim='\t', header=false,
                     columns={{'accession':'VARCHAR','organism':'VARCHAR','kingdom':'VARCHAR',
                              'length':'INTEGER','tm':'VARCHAR'}})
            )
            SELECT base.*, seq_df.sequence
            FROM base LEFT JOIN seq_df USING (accession)
            """)
        finally:
            con.close()
        return self

    def replace(self, df):
        """Replace the table's contents with a DataFrame (e.g. after adding a column)."""
        con = self._connect()
        try:
            con.register("_df", df)
            con.execute(f"CREATE OR REPLACE TABLE {self.table} AS SELECT * FROM _df")
        finally:
            con.close()
        return self

    # finders return a lazy, chainable Query
    def sql(self, query):
        """Run any DuckDB SQL against this database, return a DataFrame.

        For OLAP the finders do not cover (group-by, window functions, joins).
        Reference the table by its name, e.g. f"... FROM {db.table} ...".
        """
        con = self._connect()
        try:
            return con.sql(query).df()
        finally:
            con.close()

    def all(self):
        return Query(self)

    def positives(self):
        return Query(self, where=["label = 1"], columns=self.POS)

    def negatives(self):
        return Query(self, where=["label = 0"], columns=self.NEG)

    def features(self):
        return Query(self, columns=self.SHARED)

    def by_accession(self, accession):
        return Query(self, where=[f"accession = {_sql_str(accession)}"])

    def by_kingdom(self, kingdom):
        return Query(self, where=[f"kingdom = {_sql_str(kingdom)}"])

    def by_length(self, low, high):
        return Query(self, where=[f"length BETWEEN {int(low)} AND {int(high)}"])

    def count(self):
        con = self._connect()
        try:
            return con.execute(f"SELECT count(*) FROM {self.table}").fetchone()[0]
        finally:
            con.close()


def to_fasta(df):
    """FASTA text (sequence on one line) from a DataFrame with accession + sequence."""
    return "\n".join(f">{acc}\n{seq}" for acc, seq in zip(df["accession"], df["sequence"]))


class Query:
    """A lazy, chainable query over a ProteinDB table (Spring-Data-JPA flavour).

    Chain .where()/.select()/.limit()/.order() or the by_* finders, then call a
    terminal (.df(), .count(), .first(), .to_fasta()). Nothing runs and no
    connection is held until a terminal is called, which opens and closes its own.

        db.all().where("kingdom = 'Metazoa'").where("label = 0").select("accession, length").df()
        db.positives().by_kingdom("Metazoa").by_length_between(40, 300).limit(5).df()
        db.negatives().by_kingdom("Plants").count()
    """

    def __init__(self, db, where=(), columns="*", limit=None, order=None, group=()):
        self.db = db
        self._where = list(where)
        self._columns = columns
        self._limit = limit
        self._order = order
        self._group = list(group)

    def _copy(self, **kw):
        state = dict(where=self._where, columns=self._columns,
                     limit=self._limit, order=self._order, group=self._group)
        state.update(kw)
        return Query(self.db, **state)

    # --- chaining (each returns a new Query) ---
    def where(self, condition):
        return self._copy(where=self._where + [condition])

    def select(self, columns):
        return self._copy(columns=columns)

    def limit(self, n):
        return self._copy(limit=int(n))

    def order(self, expr):
        return self._copy(order=expr)

    def group_by(self, *columns):
        return self._copy(group=list(columns))

    # --- derived finders (no SQL needed) ---
    def by_kingdom(self, kingdom):
        return self.where(f"kingdom = {_sql_str(kingdom)}")

    def by_length_between(self, low, high):
        return self.where(f"length BETWEEN {int(low)} AND {int(high)}")

    def by_accession(self, accession):
        return self.where(f"accession = {_sql_str(accession)}")

    # --- terminals (open + close the connection here) ---
    def _relation(self, con):
        rel = con.table(self.db.table)
        for cond in self._where:
            rel = rel.filter(cond)
        if self._columns != "*":
            rel = rel.project(self._columns)
        if self._order:
            rel = rel.order(self._order)
        if self._limit is not None:
            rel = rel.limit(self._limit)
        return rel

    def df(self):
        con = self.db._connect()
        try:
            return self._relation(con).df()
        finally:
            con.close()

    def count(self):
        """Total row count, or (with group_by) a DataFrame of counts per group."""
        con = self.db._connect()
        try:
            rel = con.table(self.db.table)
            for cond in self._where:
                rel = rel.filter(cond)
            if self._group:
                cols = ", ".join(self._group)
                return rel.aggregate(f"{cols}, count(*) AS n", cols).order(cols).df()
            return rel.aggregate("count(*)").fetchone()[0]
        finally:
            con.close()

    def first(self):
        rows = self.limit(1).df()
        return rows.iloc[0] if len(rows) else None

    def to_fasta(self):
        return to_fasta(self.select("accession, sequence").df())

    def __repr__(self):
        return (f"Query(table={self.db.table!r}, where={self._where}, "
                f"columns={self._columns!r}, limit={self._limit})")


def main():
    parser = argparse.ArgumentParser(description="Build the proteins table in DuckDB.")
    parser.add_argument("--db", default=DEFAULT_DB, help="database file")
    parser.add_argument("--pos", nargs=2, default=DEFAULT_POSITIVE,
                        metavar=("TSV", "FASTA"), help="positive tsv + fasta")
    parser.add_argument("--neg", nargs=2, default=DEFAULT_NEGATIVE,
                        metavar=("TSV", "FASTA"), help="negative tsv + fasta")
    args = parser.parse_args()

    db = ProteinDB(args.db)
    db.build(positive=args.pos, negative=args.neg)
    print("total proteins:", db.count())
    print(db.all()["label"].value_counts().sort_index())


if __name__ == "__main__":
    main()

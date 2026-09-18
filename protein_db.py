"""protein_db.py - load the signal-peptide datasets into DuckDB and query them.

In a notebook:
    from protein_db import ProteinDB

    db = ProteinDB("analysis.duckdb")
    db.build()                  # (re)build the table from the TSV/FASTA files
    db.count()
    db.positives().df()         # any finder -> pandas via .df()

From the shell:
##    python protein_db.py                    # build with the default file names
    python protein_db.py --db other.duckdb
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
                acc, chunks = line[1:], []
            elif line:
                chunks.append(line)
    if acc:
        seqs[acc] = "".join(chunks)
    return seqs


def _sql_str(value):
    """Quote a value as a SQL string literal (escapes single quotes)."""
    return "'" + str(value).replace("'", "''") + "'"


class ProteinDB:
    """Owns the DuckDB connection; finders return DuckDB relations.

    Relations print as tables, have `.df()` for pandas, and can be chained
    (e.g. `db.positives().filter("kingdom = 'Metazoa'")`).

    positives()/negatives() keep only their own annotation column;
    features() drops both annotations, so it is safe to use as ML input.

    Prefer Abstractions inspired by Spring Data JPA
    """

    SHARED = "accession, label, organism, kingdom, length, sequence"
    POS = "accession, label, organism, kingdom, length, cleavage_site, sequence"
    NEG = "accession, label, organism, kingdom, length, tm_within_90, sequence"

    def __init__(self, db_path=DEFAULT_DB, table="proteins"):
        self.db_path = str(db_path)
        self.table = table
        self.con = duckdb.connect(self.db_path)

    # lifecycle
    def close(self):
        self.con.close()

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()

    def __repr__(self):
        return f"ProteinDB({self.db_path!r}, table={self.table!r})"

    def exists(self):
        """True if the table has already been built in this database file."""
        return self.con.execute(
            "SELECT count(*) FROM information_schema.tables WHERE table_name = ?",
            [self.table],
        ).fetchone()[0] > 0

    def build(self, positive=DEFAULT_POSITIVE, negative=DEFAULT_NEGATIVE):
        """(Re)build the table from the positive/negative (tsv, fasta) pairs."""
        pos_tsv, pos_fasta = positive
        neg_tsv, neg_fasta = negative

        seqs = {**read_fasta(pos_fasta), **read_fasta(neg_fasta)}
        seq_df = pd.DataFrame(seqs.items(), columns=["accession", "sequence"])
        self.con.register("seq_df", seq_df)
        try:
            self.con.execute(f"DROP TABLE IF EXISTS {self.table}")
            self.con.execute(f"""
            CREATE TABLE {self.table} AS
            WITH base AS (
                SELECT accession, 1 AS label, organism, kingdom, length,
                       cleavage_site, NULL::INTEGER AS tm_within_90
                FROM read_csv({_sql_str(pos_tsv)}, delim='\\t', header=false,
                     columns={{'accession':'VARCHAR','organism':'VARCHAR','kingdom':'VARCHAR',
                              'length':'INTEGER','cleavage_site':'INTEGER'}})
                UNION ALL
                SELECT accession, 0 AS label, organism, kingdom, length,
                       NULL::INTEGER AS cleavage_site,
                       CASE WHEN tm = 'true' THEN 1 ELSE 0 END AS tm_within_90
                FROM read_csv({_sql_str(neg_tsv)}, delim='\\t', header=false,
                     columns={{'accession':'VARCHAR','organism':'VARCHAR','kingdom':'VARCHAR',
                              'length':'INTEGER','tm':'VARCHAR'}})
            )
            SELECT base.*, seq_df.sequence
            FROM base LEFT JOIN seq_df USING (accession)
            """)
        finally:
            self.con.unregister("seq_df")
        return self

    # All Getters
    @property
    def t(self):
        # Looked up fresh each time, so it never points at a dropped table.
        return self.con.table(self.table)

    def all(self):
        return self.t

    def positives(self):
        return self.t.filter("label = 1").project(self.POS)

    def negatives(self):
        return self.t.filter("label = 0").project(self.NEG)

    def features(self):
        return self.t.project(self.SHARED)

    def by_accession(self, accession):
        return self.t.filter(f"accession = {_sql_str(accession)}")

    def by_kingdom(self, kingdom):
        return self.t.filter(f"kingdom = {_sql_str(kingdom)}")

    def by_length(self, low, high):
        return self.t.filter(f"length BETWEEN {int(low)} AND {int(high)}")

    def count(self):
        return self.con.execute(f"SELECT count(*) FROM {self.table}").fetchone()[0]

    def sql(self, query):
        """Run any SQL against the database; returns a relation."""
        return self.con.sql(query)


def to_fasta(relation):
    """FASTA text (sequence on one line) from any relation with accession + sequence."""
    rows = relation.project("accession, sequence").fetchall()
    return "\n".join(f">{acc}\n{seq}" for acc, seq in rows)


def main():
    parser = argparse.ArgumentParser(description="Build the proteins table in DuckDB.")
    parser.add_argument("--db", default=DEFAULT_DB, help="database file")
    parser.add_argument("--pos", nargs=2, default=DEFAULT_POSITIVE,
                        metavar=("TSV", "FASTA"), help="positive tsv + fasta")
    parser.add_argument("--neg", nargs=2, default=DEFAULT_NEGATIVE,
                        metavar=("TSV", "FASTA"), help="negative tsv + fasta")
    args = parser.parse_args()

    with ProteinDB(args.db) as db:
        db.build(positive=args.pos, negative=args.neg)
        print("total proteins:", db.count())
        print(db.sql(f"SELECT label, count(*) AS n FROM {db.table} "
                     "GROUP BY label ORDER BY label"))


if __name__ == "__main__":
    main()

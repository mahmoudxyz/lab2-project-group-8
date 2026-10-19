import numpy as np
import pandas as pd

AA_ALPHABET = set("ACDEFGHIKLMNPQRSTVWY")

UPSTREAM = 13
DOWNSTREAM = 2
WINDOW_LENGTH = UPSTREAM + DOWNSTREAM

POSITIONS = list(range(-UPSTREAM, 0)) + list(range(1, DOWNSTREAM + 1))


SWISSPROT_PCT = {
    "A": 8.26, "R": 5.53, "N": 4.06, "D": 5.46, "C": 1.39,
    "Q": 3.93, "E": 6.71, "G": 7.07, "H": 2.28, "I": 5.90,
    "L": 9.65, "K": 5.79, "M": 2.41, "F": 3.87, "P": 4.75,
    "S": 6.67, "T": 5.37, "W": 1.11, "Y": 2.92, "V": 6.85,
}


def compute_background_frequencies(source="swissprot"):
    if source == "swissprot":
        return {aa: pct / 100 for aa, pct in SWISSPROT_PCT.items()}
    if source == "uniform":
        return {aa: 1 / len(AA_ALPHABET) for aa in sorted(AA_ALPHABET)}
    raise ValueError(f"Unknown source {source!r}; use 'swissprot' or 'uniform'.")


def is_valid_window(window, expected_length=WINDOW_LENGTH, alphabet=AA_ALPHABET):
    return len(window) == expected_length and set(window) <= alphabet


def window_from_sequence(sequence, cleavage_site, upstream=UPSTREAM, downstream=DOWNSTREAM):
    start = cleavage_site - upstream
    end = cleavage_site + downstream
    if start < 0 or end > len(sequence):
        return None
    return sequence[start:end]


def build_count_matrix(windows, positions=POSITIONS, alphabet=AA_ALPHABET, pseudocount=1):
    residues = sorted(alphabet)
    counts = pd.DataFrame(float(pseudocount), index=residues, columns=positions)
    for w in windows:
        if len(w) != len(positions):
            raise ValueError(f"Window {w!r} has length {len(w)}, expected {len(positions)}.")
        for pos, aa in zip(positions, w):
            if aa not in alphabet:
                raise ValueError(f"Residue {aa!r} in window {w!r} is not in the alphabet.")
            counts.at[aa, pos] += 1
    return counts


def counts_to_pspm(counts):
    return counts / counts.sum(axis=0)


def pspm_to_pswm(pspm, background):
    bg = pd.Series(background).reindex(pspm.index)
    if bg.isna().any():
        raise ValueError(f"Background missing for: {list(bg.index[bg.isna()])}")
    return np.log(pspm.div(bg, axis=0))


def build_pswm(windows, background, positions=POSITIONS, alphabet=AA_ALPHABET, pseudocount=1):
    counts = build_count_matrix(windows, positions, alphabet, pseudocount)
    return pspm_to_pswm(counts_to_pspm(counts), background)


def score_window(window, pswm, positions=POSITIONS):
    if len(window) != len(positions):
        raise ValueError(f"Window has length {len(window)}, expected {len(positions)}.")
    rows = pswm.index.get_indexer(list(window))
    cols = pswm.columns.get_indexer(positions)
    if (rows < 0).any():
        bad = sorted({a for a, r in zip(window, rows) if r < 0})
        raise ValueError(f"Residues not in PSWM: {bad}")
    if (cols < 0).any():
        raise ValueError("Some positions are not columns of the PSWM.")
    return float(pswm.to_numpy()[rows, cols].sum())


def scan_sequence(sequence, pswm, n_terminal=90, window_length=WINDOW_LENGTH, upstream=UPSTREAM):
    region = sequence[:n_terminal]
    positions = list(pswm.columns)
    best_score, best_site = -np.inf, None
    for start in range(len(region) - window_length + 1):
        window = region[start:start + window_length]
        if not set(window) <= set(pswm.index):
            continue
        s = score_window(window, pswm, positions)
        if s > best_score:
            best_score, best_site = s, start + upstream
    return best_score, best_site

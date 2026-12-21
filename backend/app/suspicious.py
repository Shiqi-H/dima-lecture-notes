"""Finds words in a transcript that look like a glossary term but are spelled differently."""

from dataclasses import dataclass


@dataclass(frozen=True)
class Suspect:
    start: int  # index of the first word in the transcript
    length: int  # how many words, e.g. 2 for "Rigor Pod"
    text: str
    suggestion: str
    score: float


def similarity(a: str, b: str) -> float:
    """1 - normalized Levenshtein distance, case-insensitive."""
    from rapidfuzz.distance import Levenshtein
    return Levenshtein.normalized_similarity(a.lower(), b.lower())


def find_suspects(
    words: list[str],
    terms: list[str],
    threshold: float = 0.7,
    min_len: int = 5,
    max_words: int = 3,
) -> list[Suspect]:
    """Runs of up to max_words words that are close to a term but not equal.

    Overlapping runs ("Widgit" and "a Widgit") are reported once: the one with
    the best score wins, shorter on ties. Runs with a correct term are skipped.
    """
    keys = {t.replace(" ", "").lower(): t for t in terms}
    # Reserve exact phrases before scoring overlapping windows.
    phrases = {tuple(t.lower().split()) for t in terms}
    used = set()
    for i in range(len(words)):
        for length in range(1, min(max_words, len(words)-i)+1):
            if tuple(w.lower() for w in words[i:i+length]) in phrases:
                used.update(range(i, i+length))
    candidates = []
    for length in range(1, max_words + 1):
        for i in range(len(words) - length + 1):
            text = " ".join(words[i : i + length])
            joined = text.replace(" ", "").lower()
            if used.intersection(range(i, i + length)) or len(joined) < min_len:
                continue
            best = max(keys, key=lambda k: similarity(joined, k), default=None)
            score = similarity(joined, best) if best else 0
            if score >= threshold and text.lower() != keys[best].lower():
                candidates.append(Suspect(i, length, text, keys[best], round(score, 2)))
    found = []
    for s in sorted(candidates, key=lambda s: (-s.score, s.length)):
        span = range(s.start, s.start + s.length)
        if not used.intersection(span):
            found.append(s)
            used.update(span)
    return sorted(found, key=lambda s: s.start)

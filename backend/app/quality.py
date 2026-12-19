"""Finds the places where Whisper most likely went wrong.

Whisper sometimes gets stuck and writes the same sentence again and again, or
the same few words inside one sentence. These places are shown to the user as
"to check", so they know where to listen again.
"""

import re
from difflib import SequenceMatcher
from typing import Literal, Protocol

from pydantic import BaseModel

# a run of at least this many almost identical sentences is suspicious
MIN_REPEATED_SENTENCES = 3
SIMILARITY = 0.95
# a phrase said at least this many times in a row inside one sentence
MIN_REPEATED_PHRASE = 3


class TimedText(Protocol):
    start: float
    end: float
    text: str


class Issue(BaseModel):
    start: float
    end: float
    kind: Literal["repeated_sentences", "repeated_phrase"]


def _normalize(text: str) -> str:
    return re.sub(r"[^\w\s]", "", text.lower()).strip()


def _similar(a: str, b: str) -> bool:
    return SequenceMatcher(None, _normalize(a), _normalize(b)).ratio() >= SIMILARITY


def repeated_sentences(sentences: list[TimedText]) -> list[Issue]:
    """Runs of consecutive sentences that say (almost) the same thing."""
    issues = []
    first = 0
    for i in range(1, len(sentences) + 1):
        if i < len(sentences) and _similar(sentences[i - 1].text, sentences[i].text):
            continue
        if i - first >= MIN_REPEATED_SENTENCES:
            issues.append(
                Issue(
                    start=sentences[first].start,
                    end=sentences[i - 1].end,
                    kind="repeated_sentences",
                )
            )
        first = i
    return issues


def has_repeated_phrase(text: str) -> bool:
    """True if some phrase appears MIN_REPEATED_PHRASE times in a row,
    e.g. "the state the state the state"."""
    words = _normalize(text).split()
    for size in range(1, len(words) // MIN_REPEATED_PHRASE + 1):
        for i in range(len(words) - size * MIN_REPEATED_PHRASE + 1):
            phrase = words[i : i + size]
            if all(
                words[i + k * size : i + (k + 1) * size] == phrase
                for k in range(1, MIN_REPEATED_PHRASE)
            ):
                return True
    return False


def find_issues(sentences: list[TimedText]) -> list[Issue]:
    """All the suspicious places, in order of time."""
    issues = repeated_sentences(sentences) + [
        Issue(start=s.start, end=s.end, kind="repeated_phrase")
        for s in sentences
        if has_repeated_phrase(s.text)
    ]
    return sorted(issues, key=lambda issue: issue.start)

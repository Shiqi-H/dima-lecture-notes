"""Speech-to-text with Whisper, running on this machine."""

import os
from collections.abc import Callable, Iterable, Sequence
from functools import lru_cache

from pydantic import BaseModel

from .suspicious import find_suspects
from .quality import Issue, find_issues

MODEL = os.environ.get("WHISPER_MODEL", "small")
DEVICE = os.environ.get("WHISPER_DEVICE", "cpu")

SENTENCE_END = (".", "?", "!", "…", "。", "？", "！")
# cut very long sentences, so that tapping one still jumps to a precise point
MAX_WORDS = 40
# more would not fit in the 223 tokens of the hint anyway
MAX_TERMS = 100


class Word(BaseModel):
    start: float
    end: float
    text: str


class Sentence(BaseModel):
    start: float
    end: float
    text: str
    words: list[Word]
    checks: list[str] = []


class Transcript(BaseModel):
    language: str
    duration: float
    sentences: list[Sentence]
    # places where the transcription is probably wrong
    issues: list[Issue] = []


@lru_cache(maxsize=1)
def _load_model():
    from faster_whisper import WhisperModel

    try:
        # no network needed if the model was already downloaded
        return WhisperModel(MODEL, device=DEVICE, local_files_only=True)
    except FileNotFoundError:
        return WhisperModel(MODEL, device=DEVICE)


def hotwords(terms: Sequence[str]) -> str | None:
    """Glossary terms as a hint for Whisper, most important first.

    faster-whisper keeps only the first 223 tokens of the hint and sends it with
    every 30 s window. initial_prompt instead is pushed out by the text already
    transcribed after the first windows.
    """
    unique = list(dict.fromkeys(t.strip() for t in terms if t.strip()))
    return ", ".join(unique[:MAX_TERMS]) or None


def transcribe(
    path: str, on_progress: Callable[[float], None], terms: Sequence[str] = ()
) -> Transcript:
    """Transcribes a recording, calling on_progress with values from 0 to 1.

    terms are the course glossary, so that Whisper spells them right."""
    segments, info = _load_model().transcribe(
        path, word_timestamps=True, vad_filter=True, hotwords=hotwords(terms)
    )
    words = []
    for segment in segments:  # lazy: this loop does the actual work
        # Whisper keeps the space before a word, we need it to join them again
        words += [Word(start=w.start, end=w.end, text=w.word) for w in segment.words]
        on_progress(min(segment.end / info.duration, 1.0))
    sentences = split_sentences(words)
    issues = find_issues(sentences)
    for sentence in sentences:
        sentence.checks = [issue.kind.replace("_", " ") for issue in issues
                           if issue.start <= sentence.start < issue.end]
        if terms:
            words = [w.strip(".,?!:;") for w in sentence.text.split()]
            sentence.checks.extend(
                f"{s.text} → {s.suggestion}?" for s in
                find_suspects(words, [t[:80] for t in terms[:MAX_TERMS]], threshold=.8)
            )
    return Transcript(
        language=info.language,
        duration=info.duration,
        sentences=sentences,
        issues=issues,
    )


def split_sentences(words: Iterable[Word]) -> list[Sentence]:
    """Groups words into sentences. Whisper's own segments can be a few words
    or several sentences long."""
    sentences: list[Sentence] = []
    current: list[Word] = []

    def close():
        if current:
            sentences.append(
                Sentence(
                    start=current[0].start,
                    end=current[-1].end,
                    text="".join(w.text for w in current).strip(),
                    words=list(current),
                )
            )
            current.clear()

    for word in words:
        current.append(word)
        if word.text.endswith(SENTENCE_END) or len(current) >= MAX_WORDS:
            close()
    close()
    return sentences

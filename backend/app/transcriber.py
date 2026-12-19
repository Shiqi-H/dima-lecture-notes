"""Speech-to-text with Whisper, running on this machine."""

import os
from collections.abc import Callable, Iterable
from functools import lru_cache

from pydantic import BaseModel

from .quality import Issue, find_issues

MODEL = os.environ.get("WHISPER_MODEL", "small")
DEVICE = os.environ.get("WHISPER_DEVICE", "cpu")

SENTENCE_END = (".", "?", "!", "…", "。", "？", "！")
# cut very long sentences, so that tapping one still jumps to a precise point
MAX_WORDS = 40


class Word(BaseModel):
    start: float
    end: float
    text: str


class Sentence(BaseModel):
    start: float
    end: float
    text: str
    words: list[Word]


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


def transcribe(path: str, on_progress: Callable[[float], None]) -> Transcript:
    """Transcribes a recording, calling on_progress with values from 0 to 1."""
    segments, info = _load_model().transcribe(
        path, word_timestamps=True, vad_filter=True
    )
    words = []
    for segment in segments:  # lazy: this loop does the actual work
        # Whisper keeps the space before a word, we need it to join them again
        words += [Word(start=w.start, end=w.end, text=w.word) for w in segment.words]
        on_progress(min(segment.end / info.duration, 1.0))
    sentences = split_sentences(words)
    return Transcript(
        language=info.language,
        duration=info.duration,
        sentences=sentences,
        issues=find_issues(sentences),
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

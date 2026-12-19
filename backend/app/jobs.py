"""Transcription jobs, processed one at a time in the background."""

import logging
import os
from collections.abc import Callable, Sequence
from concurrent.futures import ThreadPoolExecutor
from enum import StrEnum
from uuid import uuid4

from pydantic import BaseModel

from .transcriber import Transcript

logger = logging.getLogger(__name__)

Transcriber = Callable[[str, Callable[[float], None], Sequence[str]], Transcript]


class Status(StrEnum):
    QUEUED = "queued"
    PROCESSING = "processing"
    DONE = "done"
    FAILED = "failed"


class Job(BaseModel):
    id: str
    status: Status = Status.QUEUED
    progress: float = 0
    error: str | None = None
    transcript: Transcript | None = None


class JobStore:
    """Keeps jobs in memory: they are lost when the server restarts."""

    def __init__(self, transcribe: Transcriber):
        self._transcribe = transcribe
        self._jobs: dict[str, Job] = {}
        self._executor = ThreadPoolExecutor(max_workers=1)

    def get(self, job_id: str) -> Job | None:
        return self._jobs.get(job_id)

    def submit(self, path: str, terms: Sequence[str] = ()) -> Job:
        """Queues the recording at path. The file is deleted afterwards."""
        job = Job(id=uuid4().hex)
        self._jobs[job.id] = job
        self._executor.submit(self._run, job, path, terms)
        return job

    def _run(self, job: Job, path: str, terms: Sequence[str]) -> None:
        def on_progress(value: float) -> None:
            job.progress = value

        job.status = Status.PROCESSING
        try:
            job.transcript = self._transcribe(path, on_progress, terms)
            job.progress = 1
            job.status = Status.DONE
        except Exception:
            logger.exception("Job %s failed", job.id)
            job.error = "Could not transcribe this recording"
            job.status = Status.FAILED
        finally:
            os.remove(path)

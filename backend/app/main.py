"""Processing service for the app.

Receives a recording and runs speech-to-text with word timestamps.
Aligns PDF slides and writes an outline of the lecture with a language model.
"""

import shutil
from functools import lru_cache
from tempfile import NamedTemporaryFile
from typing import Annotated

from fastapi import Depends, FastAPI, Form, HTTPException, UploadFile

from . import llm, outline, study
from .jobs import Job, JobStore
from .transcriber import transcribe

app = FastAPI(title="Lecture processing service")


app.include_router(study.router)
app.include_router(outline.router)
app.include_router(llm.router)


@lru_cache(maxsize=1)
def get_jobs() -> JobStore:
    return JobStore(transcribe)


Jobs = Annotated[JobStore, Depends(get_jobs)]


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/jobs", status_code=202)
def create_job(
    file: UploadFile, jobs: Jobs, terms: Annotated[str, Form()] = ""
) -> Job:
    """Uploads a recording and starts transcribing it.

    terms: glossary terms of the course, one per line, most important first."""
    with NamedTemporaryFile(delete=False) as copy:
        shutil.copyfileobj(file.file, copy)
    return jobs.submit(copy.name, terms.splitlines())


@app.get("/jobs/{job_id}")
def get_job(job_id: str, jobs: Jobs) -> Job:
    """Status of a job, with the transcript once it is done."""
    job = jobs.get(job_id)
    if job is None:
        raise HTTPException(404, "Job not found")
    return job

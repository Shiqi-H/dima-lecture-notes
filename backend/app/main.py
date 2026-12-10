"""Processing service for the app.

Plan: receive a recording, run speech-to-text (with word timestamps),
build the glossary, align slides, generate review questions.
For now there is only a health check.
"""

from fastapi import FastAPI

app = FastAPI(title="Lecture processing service")


@app.get("/health")
def health():
    return {"status": "ok"}


# TODO: POST /jobs  (upload recording, returns job id)
# TODO: GET /jobs/{job_id}  (status + transcript when done)

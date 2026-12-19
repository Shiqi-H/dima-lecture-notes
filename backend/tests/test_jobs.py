import os
import time

import pytest
from fastapi.testclient import TestClient

from app.jobs import JobStore
from app.main import app, get_jobs
from app.transcriber import Transcript, Word, split_sentences

client = TestClient(app)


@pytest.fixture
def use_transcriber():
    """Replaces Whisper with a fake, so that tests are fast."""

    def use(fake):
        jobs = JobStore(fake)
        app.dependency_overrides[get_jobs] = lambda: jobs

    yield use
    app.dependency_overrides.clear()


def upload():
    r = client.post("/jobs", files={"file": ("lecture.m4a", b"audio", "audio/mp4")})
    assert r.status_code == 202
    return r.json()["id"]


def wait_for(job_id):
    for _ in range(100):
        job = client.get(f"/jobs/{job_id}").json()
        if job["status"] in ("done", "failed"):
            return job
        time.sleep(0.02)
    raise AssertionError("job did not finish")


def test_upload_and_get_transcript(use_transcriber):
    seen = {}

    def fake(path, on_progress, terms):
        seen["path"] = path
        with open(path, "rb") as f:
            seen["content"] = f.read()
        on_progress(0.5)
        words = [Word(start=0, end=1, text=" Hello.")]
        return Transcript(
            language="en", duration=1, sentences=split_sentences(words)
        )

    use_transcriber(fake)
    job = wait_for(upload())

    assert job["status"] == "done"
    assert job["progress"] == 1
    assert job["transcript"]["language"] == "en"
    assert job["transcript"]["sentences"][0]["text"] == "Hello."
    assert job["transcript"]["sentences"][0]["words"][0]["end"] == 1
    assert seen["content"] == b"audio"


def test_recording_is_deleted_afterwards(use_transcriber):
    paths = []

    def fake(path, on_progress, terms):
        paths.append(path)
        raise ValueError("not an audio file")

    use_transcriber(fake)
    job = wait_for(upload())

    assert job["status"] == "failed"
    assert job["error"] == "Could not transcribe this recording"
    assert job["transcript"] is None
    time.sleep(0.05)
    assert not os.path.exists(paths[0])


def test_unknown_job(use_transcriber):
    use_transcriber(lambda path, on_progress, terms: None)
    assert client.get("/jobs/nope").status_code == 404


def test_file_is_required():
    assert client.post("/jobs").status_code == 422


def test_glossary_terms_reach_the_transcriber(use_transcriber):
    seen = []

    def fake(path, on_progress, terms):
        seen.append(terms)
        return Transcript(language="en", duration=0, sentences=[])

    use_transcriber(fake)
    r = client.post(
        "/jobs",
        files={"file": ("lecture.m4a", b"audio", "audio/mp4")},
        data={"terms": "Riverpod\nsetState"},
    )
    wait_for(r.json()["id"])
    wait_for(upload())  # without terms
    assert seen == [["Riverpod", "setState"], []]

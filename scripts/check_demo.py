"""Run from the root with backend/.venv/bin/python scripts/check_demo.py."""
import json
import sys
import time
from pathlib import Path

from fastapi.testclient import TestClient

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / "backend"))
from app.main import app

with TestClient(app) as client:
    for name in ("widgets", "storage"):
        base = root / "docs" / "demo" / name
        with base.with_suffix(".wav").open("rb") as audio:
            response = client.post("/jobs", files={"file": audio})
        response.raise_for_status()
        for attempt in range(600):
            job = client.get("/jobs/" + response.json()["id"]).json()
            if job["status"] in ("failed", "done"):
                break
            time.sleep(.5)
        assert job["status"] == "done", job.get("error")
        lines = job["transcript"]["sentences"]
        assert all(s["words"] for s in lines)
        with base.with_suffix(".pdf").open("rb") as pdf:
            result = client.post("/slides", files={"file": pdf}, data={
                "sentences": json.dumps([s["text"] for s in lines])})
        result.raise_for_status()
        matched = [p["index"] for p in result.json() if p["index"] is not None]
        assert len(matched) >= 2 and matched == sorted(set(matched))
        print(name, len(lines), "sentences", result.json(), flush=True)

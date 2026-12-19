# backend

Our Python processing service (FastAPI). It transcribes recordings with
[faster-whisper](https://github.com/SYSTRAN/faster-whisper), running on this machine.

| Endpoint | |
|---|---|
| `POST /jobs` | upload a recording (form field `file`), returns the job |
| `GET /jobs/{id}` | status, progress (0-1) and, when done, the transcript with its `issues` |
| `GET /health` | health check |

```bash
cd backend
python3.12 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
uvicorn app.main:app --reload   # http://localhost:8000/docs
pytest
```

The first transcription downloads the Whisper model (about 500 MB). If the download
hangs, try again with `HF_HUB_DISABLE_XET=1`.

`issues` lists the places where Whisper probably got stuck (the same sentence three
times in a row, or the same phrase three times inside one sentence), see `app/quality.py`.

Options, as environment variables: `WHISPER_MODEL` (default `small`) and
`WHISPER_DEVICE` (default `cpu`; `mps` is faster on Apple Silicon but experimental).

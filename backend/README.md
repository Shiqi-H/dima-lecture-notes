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

## Study services

- POST /slides accepts multipart fields file (unlocked, text-based PDF up to 25 MB and 200 pages) and sentences (JSON array of strings). Each result has a page title and a zero-based sentence index or null. No OCR is performed.
- POST /study accepts JSON with sentences and language (en, it or zh). To enable it, first run Ollama locally with a downloaded model that supports structured responses, then start the backend with STUDY_MODEL set to that model name. The service uses the loopback API only. Without a model, the endpoint returns 503 and the app still has local recall questions and editable terms.
- Job results include per-sentence checks for repetitions and glossary near-matches. An edit preserves the sentence timestamps.

Use a trusted private development network. This service does not authenticate clients. It processes recordings and PDFs, retains job results in memory until shutdown and deletes the temporary audio file after processing.

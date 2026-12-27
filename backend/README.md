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
- POST /outline accepts JSON with sentences, language (en, it or zh), provider, model and optional terms (`term: meaning`, from the course glossary, at most 60). It returns sections and points, each with the index of the sentence where it starts, and the technical terms. Entries that do not point to a real sentence are dropped.
- GET /providers/{provider}/models lists the models that a key can use. The providers are in `app/llm.py`.
- Both read the API key from the `X-Provider-Key` header. It is not stored or logged, but it travels over plain HTTP: use HTTPS outside of a trusted network.
- For the local provider run `ollama serve` and download a model, e.g. `ollama pull qwen3.5:9b`. No key is needed and the transcript stays on this machine.
- Job results include per-sentence checks for repetitions and glossary near-matches. An edit preserves the sentence timestamps.

Use a trusted private development network. This service does not authenticate clients. It processes recordings and PDFs, retains job results in memory until shutdown and deletes the temporary audio file after processing.

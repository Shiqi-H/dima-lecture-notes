#!/bin/bash
# Keep emulator data and generated files in this checkout.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
  backend)
    cd backend
    if [[ ! -x .venv/bin/uvicorn ]]; then
      uv venv --python 3.12
      uv pip install -r requirements-dev.txt
    fi
    exec .venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8000 ;;
  firebase)
    cd app
    args=()
    if [[ -f .firebase-emulator/firebase-export-metadata.json ]]; then args+=(--import=.firebase-emulator); fi
    exec firebase emulators:start --project demo-dima-lecture-notes --only auth,firestore --export-on-exit=.firebase-emulator "${args[@]+"${args[@]}"}" ;;
  run)
    xcrun --find simctl >/dev/null || { echo "Install Xcode and the iOS simulator runtime first."; exit 1; }
    shift
    cd app
    flutter pub get
    exec flutter run --dart-define=FIREBASE_EMULATOR=true "$@" ;;
  audio)
    for file in docs/demo/*.txt; do
      say -v Samantha -r 150 -f "$file" -o "${file%.txt}.aiff"
      afconvert -f WAVE -d LEI16 "${file%.txt}.aiff" "${file%.txt}.wav"
    done ;;
  *) echo "Use $0 audio | backend | firebase | run [-d simulator-id]"; exit 1 ;;
esac

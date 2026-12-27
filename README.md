# Lecture Notes - DIMA Project A.Y. 2026-2027

Project for the **Design and Implementation of Mobile Applications (DIMA)** course at Politecnico di Milano.

**Team:**

| Name | Person code |
|---|---|
| Shiqi Huang | 11111452 |
| Samuele Segrini | 10817984 |
| Xinyue Zhang | 11121670 |

## The idea

We all record lectures but almost never listen to them again, because finding the
right 2 minutes in a 90 minute recording is painful. So we are building an app that
turns a lecture recording into notes you can actually study from:

- import a recording of a lecture
- transcription with word-level timestamps
- tap a sentence in the transcript to jump to that point in the audio
- a bilingual glossary per course (useful for us since most of us are not native English speakers)
- align the transcript with the slides
- an outline and a mind map of the lecture, tap a point to hear it, with a reminder before the exam
- two-pane layout on tablets

## Repository organization

| Folder | What's inside |
|---|---|
| [`app/`](app) | Flutter app (iOS + Android) |
| [`backend/`](backend) | Our Python processing service (FastAPI) |
| [`docs/`](docs) | Design Document and presentation (later) |

## Tech stack

- **Flutter** + **Riverpod** for state management, **go_router** for navigation
- **Firebase**: Auth for the accounts, Firestore for lectures and transcripts. Recordings stay on the device
- **Python 3.12 / FastAPI** service for the heavy processing (speech-to-text, glossary, slide alignment)

## Run on iPhone or iPad

The development target is iOS 15 or later. Use Flutter with Dart 3.14.2 or newer in the 3.x series, Xcode with an iOS runtime, Firebase CLI, Java 21, uv and Python 3.12. Open the iOS Simulator. Run these commands from the checkout root in separate terminals.

```bash
./scripts/ios-demo.sh firebase
./scripts/ios-demo.sh backend
./scripts/ios-demo.sh run -d <simulator-id>
```

Find the device ID with `flutter devices`. Use a free local port set (9099, 8080, 8000). If an emulator is already running, verify its project and configuration before reusing it. The Firebase project is demo-dima-lecture-notes. The included Firebase options are emulator placeholders. Register a disposable account in the app. No production project or Apple signing team is bundled.

For a signed iPhone build, select the team for Runner in app/ios/Runner.xcworkspace. On an isolated trusted LAN, use the Mac's reachable address for the Auth and Firestore host fields in a local copy of app/firebase.json and pass that config to the Firebase CLI. Bind Uvicorn to the same interface. Pass `--dart-define=DEV_HOST=<Mac-hostname>.local` to the run script. Optional API_URL overrides only the processing service. Do not expose the emulators or processing service to the public internet.

See [the demo runbook](docs/README.md), [design and testing](docs/Design-and-testing.pdf), [technical presentation](docs/Presentation.pdf) and [processing endpoints](backend/README.md). The outline needs a language model, chosen in Settings: Ollama on the computer that runs the backend, or a cloud provider (GPT, DeepSeek, Kimi, Qwen, Gemini) with your own API key. Everything else works without it.

## Verification

```bash
(cd app && flutter analyze && flutter test --coverage --branch-coverage && python3 ../scripts/coverage.py)
(cd backend && .venv/bin/pytest --cov=app --cov-branch)
(cd app && firebase emulators:exec --config firebase.test.json --project demo-dima-rules --only auth,firestore "python3.12 ../scripts/check_rules.py")
./scripts/ios-demo.sh audio
backend/.venv/bin/python scripts/check_demo.py
```

CI also defines a macOS iOS simulator build. Production Firebase provisioning, signing, [remaining device checks](docs/ios-testing.md) and the live presentation remain device or team tasks.

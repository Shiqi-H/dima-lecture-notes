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
- review questions + spaced repetition reminders before the exam
- two-pane layout on tablets

## Repository organization

| Folder | What's inside |
|---|---|
| [`app/`](app) | Flutter app (iOS + Android) |
| [`backend/`](backend) | Our Python processing service (FastAPI) |
| [`docs/`](docs) | Design Document and presentation (later) |

## Tech stack

- **Flutter** + **Riverpod** for state management, **go_router** for navigation
- **Firebase** (Auth, Firestore, Storage) - not set up yet
- **Python 3.12 / FastAPI** service for the heavy processing (speech-to-text, glossary, slide alignment)

## How to run

App:

```bash
cd app
flutter pub get
flutter run
```

Backend: see [`backend/README.md`](backend/README.md).

Tests:

```bash
cd app && flutter analyze && flutter test
cd backend && pytest
```

CI runs both on every push / PR (GitHub Actions).

## Status / TODO

- [x] Project skeleton
- [ ] Firebase setup (`flutterfire configure`)
- [ ] Import recording
- [ ] Choose the speech-to-text provider (needs word timestamps)
- [ ] Transcript view with tap-to-seek
- [ ] Glossary, slides, review questions
- [ ] Design Document

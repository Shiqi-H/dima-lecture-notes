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
- **Firebase**: Auth for the accounts, Firestore for lectures and transcripts. Recordings stay on the device
- **Python 3.12 / FastAPI** service for the heavy processing (speech-to-text, glossary, slide alignment)

## How to run

App, with the Firebase emulators (no Firebase account needed, but the
[Firebase CLI](https://firebase.google.com/docs/cli) and Java are):

```bash
cd app
firebase emulators:start --project demo-dima-lecture-notes --import=.firebase-emulator --export-on-exit
```

and in another terminal:

```bash
cd app
flutter pub get
flutter run --dart-define=FIREBASE_EMULATOR=true
```

Without `FIREBASE_EMULATOR` the app uses the project in `lib/firebase_options.dart`, which is only a
placeholder until we run `flutterfire configure`.

Importing a recording needs the backend running, see [`backend/README.md`](backend/README.md).
The emulators find it on their own.

On a real phone, with the phone and the computer on the same network, start the backend with
`--host 0.0.0.0` and run:

```bash
flutter run --release --dart-define=API_URL=http://<address of the computer>:8000
```

With an iPhone and a Mac the address can be `$(scutil --get LocalHostName).local`. The first time, choose
your team in Xcode (`open ios/Runner.xcworkspace`, *Signing & Capabilities*). An app signed with a free
Apple account stops opening after 7 days and has to be installed again. Networks that keep devices apart,
like the ones of many universities, do not work: connect the computer to the hotspot of the phone.

Tests:

```bash
cd app && flutter analyze && flutter test
cd backend && pytest
```

CI runs both on every push / PR (GitHub Actions).

## Status / TODO

- [x] Project skeleton
- [x] Accounts, lectures and transcripts saved in Firestore
- [ ] Create the real Firebase project (`flutterfire configure`, `firebase deploy --only firestore`)
- [x] Import recording
- [x] Choose the speech-to-text provider (needs word timestamps): Whisper, in our backend
- [x] Transcript view with tap-to-seek
- [ ] Glossary: page done, still with fake data
- [ ] Review questions
- [ ] Slides
- [ ] Design Document

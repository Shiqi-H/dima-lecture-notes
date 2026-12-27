# Where our data lives, and why

Not everything goes to Firebase. We split the data by size, by who owns it and by
who needs to read it. "Now" is what the code does today, "Planned" is not built yet.

| Data | Where | Why | Status |
| --- | --- | --- | --- |
| Recording (audio file) | App documents folder on the device (`RecordingStorage`) | Tens to hundreds of MB. Playing and seeking need the file locally, also offline | Now |
| Recording backup | Cloud Storage | So a lecture can be played on another device. Uploaded once, downloaded only when the device does not have it | Planned |
| Recording sent for transcription | Temporary file on the backend, deleted when the job ends (`jobs.py`) | The backend only needs it while Whisper runs | Now |
| Lectures (title, course, date, running job) | Firestore `users/{uid}/lectures` | They belong to the user, not to a device: signing in on a new phone shows them | Now |
| Transcripts | Firestore `users/{uid}/transcripts/{lectureId}` | Same as lectures. Kept apart because they are big: the lecture list does not download them | Now |
| Translation language | Firestore `users/{uid}` | A user choice, the same on all their devices | Now |
| Transcription jobs | Backend memory | Simple, but lost when the backend restarts (the app then uploads again) | Now |
| Transcription jobs | Firestore, written by the backend | The app listens instead of polling every second, and jobs survive a restart | Planned |
| Slide PDF | Device documents folder | Fast local preview. The server extracts text during alignment | Now |
| Glossary | Firestore `users/{uid}/terms` | Course and normalized term identify an entry. User edits override DIMA starter terms | Now |
| Slide anchors, exam date and outline | Firestore `users/{uid}/study/{lectureId}` | Shared independently from audio and PDF files | Now |
| API keys of the AI providers, chosen model | Keychain (iOS) or Keystore (Android) | Secrets stay on the device and never reach Firestore. One entry per account | Now |
| One-time reminders | OS notification scheduler | Permission is requested on demand | Now |
| Playback position | Firestore | Start a lecture on the phone, go on from the same sentence on the tablet | Planned |
| Device-only settings (reminder time, upload on Wi-Fi only) | `shared_preferences` | Small and about this device only, no reason to sync | Planned |

## Why not everything in the cloud

- Audio is large and is only ever played on the device that has it. Keeping it
  local means playback works offline and does not wait for a download.
- Firestore keeps a local cache of what the app has read, so lectures and
  transcripts can still be opened offline after the first time.

## Why not everything on the device

- A lecture and its transcript belong to the user. If they change or lose their
  phone, or use a tablet as well, the data must still be there.
- The backend writes results that the app must see, so there has to be a
  shared place anyway.

## Access rules

All user data is under `users/{uid}`. `app/firestore.rules` allows reading and
writing it only to the signed-in user with that `uid`. We checked this by hand
against the Firestore emulator: another user and a signed-out client get 403.

## Limits to keep in mind

- A Firestore document can be at most 1 MiB. A transcript stores sentences only
  (start, end, text and optional checks). Our estimate for a 90-minute lecture is about 100-150 KB. Word-level
  timestamps would make it much bigger: if we need them, they will go in
  separate documents.
- The backend has no authentication yet: anyone on the same network could send it
  a file. Fine for the demo on our own network, not for a real deployment.

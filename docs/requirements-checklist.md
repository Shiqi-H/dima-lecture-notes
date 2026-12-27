# Course requirements audit · 21 December 2026

This review covers the iOS working copy. The planning snapshot below describes an earlier branch. The course introduction (pp. 6–9) and lecture criteria are distinguished from lab recommendations and release work.

| Course criterion | Current evidence | Outstanding |
|---|---|---|
| Original idea and connected screens | Recording → transcript → synchronized slides → outline and mind map. Course terms link vocabulary to the recording. | Demonstrate the complete flow live. |
| Architecture, asynchronous processing and data | [Design and testing](Design-and-testing.pdf) explains Riverpod, repositories, device files, Firestore, job polling and a worker queue. | Explain the local media trade-off at the exam. |
| External service beyond Firebase | FastAPI runs Whisper and PDF alignment on the demo host. | Outlines from uncorrected long transcripts and cloud models are unverified. |
| Custom design, English interface and multiple devices | Shared colors, lecture tiles, progress indicators and a persistent tablet library. Translations are study content. | Check rotation and split view. |
| Testing and defects | [Reproduction steps](ios-testing.md), [results](evidence.txt) and regression tests. Confirming the exam calendar without tapping a date failed on both devices. A default date now makes confirmation effective. Term matching avoids substrings and edits retain other translations. | Verify native dialogs and delivery separately. |
| English report and technical presentation | [Report](Design-and-testing.pdf), [slides](Presentation.pdf), [timed rehearsal and two sample lectures](README.md). | The team must present and answer questions. |

## Lab recommendations

- Labs 1, 4 and 6 cover styling, navigation and reuse. Shared widgets and services are in app/lib. The outline and mind map have a 2× text test. A complete accessibility pass remains open.
- Labs 3 and 5 cover configuration, permissions and tests. The demo uses local services, requests alerts on demand and validates generated content. Unit suites use fakes and the simulator suite exercises native plugins and local services.
- Lab 5 coverage includes line and branch counts. The report describes individual exam-cutoff conditions. No suite-wide condition percentage is available. The dependency diagram is informal. Formal UML is optional.
- Keep production credentials and build products out of the source submission. A signed device build is needed only for a physical-device demo.

---

## Historical planning snapshot (19 December 2026)


What Baresi and Simone asked for in lectures and labs, and where we are.
Status checked on 19/12/2026 against `main` (scaffold only) and PR #1
(transcription, import, tap-to-seek, accounts, glossary page, not merged yet).

Legend: ✅ done · 🟡 started · ❌ missing

## Grading criteria

| Requirement | Source | Status | Notes |
|---|---|---|---|
| Clear software architecture (layers, how classes interact) | Baresi 16/11 | 🟡 | `models / providers / services / screens / widgets` in the app. No architecture diagram yet |
| Novel idea, not another social network | Baresi 17/9, 16/11 | ✅ | Approved by Baresi |
| Meaningful flow across several screens | Baresi 17/9, 5/10 | 🟡 | PR #1: login, lectures, lecture, glossary. Missing: courses, review, settings |
| Non-trivial data management, not only on the device | Baresi 17/9 | 🟡 | PR #1: Firestore through the emulators. No real Firebase project yet |
| Explain why we chose this storage (local vs remote) | Baresi 14/12 | ❌ | Goes in the design document |
| Async / background work, UI never blocks | Baresi 17/9 | 🟡 | PR #1: transcription job with progress polling |
| At least one external service, more than Firebase | Baresi 17/9, 16/11 | 🟡 | Our FastAPI service with Whisper. LLM not chosen yet |
| Custom look and feel, not only default Material | Baresi 17/9, 16/11 | ❌ | |
| Real multi-device support, not only stretching | Baresi 16/11 | 🟡 | `kTabletBreakpoint = 600`, two-pane in PR #1 |
| UI and documents in English | Baresi 16/11, 14/12 | 🟡 | PR #1 screens are English. Glossary translations are content, not UI |
| Testing campaign with evidence | Baresi 17/9, 14/12 | 🟡 | PR #1: about 54 Dart tests, 11 pytest. No coverage numbers, no list of bugs found |
| Tests run with tools, not "a friend tried it" | Baresi 14/12 | ✅ | CI runs `flutter test` and `pytest` |
| Report tests that found bugs | Baresi 17/9, 14/12 | ❌ | Start a "bugs found by tests" list in the test document |
| Design document (architecture, libraries, testing, coverage; not one page per screen) | Baresi 17/9, 16/11 | ❌ | |
| Test document (or a section of the design document) | Baresi 16/11 | ❌ | |
| 15 min presentation (~12 min), technical, not a screenshot tour | Baresi 16/11 | ❌ | |
| Planned live demo with our own data | Baresi 16/11 | ❌ | Pick 2–3 processed lectures in advance |

## From the labs (Simone)

| Requirement | Source | Status | Notes |
|---|---|---|---|
| Design contract: colors, fonts, components, icons, target devices | Lab 1 | ❌ | |
| Components defined once and reused, design tokens | Lab 1, Lab 6 | ❌ | |
| No API keys in Git | Lab 3 | ✅ | No keys yet: Whisper runs locally. Keep it that way when we add an LLM |
| Network code separated from UI (repository pattern) | Lab 4 | 🟡 | PR #1: `services/` behind providers |
| Tablet support | Lab 4 | 🟡 | See multi-device above |
| Every button usable with large font | Lab 4 | ❌ | Add a widget test with a big `TextScaler` |
| Permissions asked only when needed | Lab 5 | ❌ | Needed for notifications (review reminders) |
| Line / branch / condition coverage reported | Lab 5 | ❌ | Add `flutter test --coverage --branch-coverage` and `pytest --cov --cov-branch` to CI |
| All tests pass before each commit | Lab 5 | ✅ | CI on every push |
| Fake services in tests, and tests for the real ones too | Lab 5 | 🟡 | PR #1 has fakes in `test/helpers.dart` |
| UML diagrams (bonus) | Lab 5 | ❌ | |
| Validate external data, never crash | Lab 6 | 🟡 | Needed for LLM output (glossary, review questions) |
| Upload only our source code, not `build/` or libraries | Baresi 17/9 | – | At submission time |

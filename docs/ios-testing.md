# iOS integration record · 21 December 2026

The Flutter integration test runs one connected workflow per device. It uses disposable Auth emulator accounts, Firestore emulator data and a running local Whisper service. Test fixtures replace only the two file selections. The app copies and processes actual WAV and PDF bytes. The simulated notification permission is provisional.

## Reproduce

Use the root README prerequisites. In separate terminals at the repository root run these commands, leaving each server running. To write a real outline, also start Ollama and pass `--dart-define=OUTLINE_MODEL=<name>` with a model that you downloaded. Without it that step is skipped.

```sh
./scripts/ios-demo.sh audio
./scripts/ios-demo.sh firebase
./scripts/ios-demo.sh backend
python3 -m http.server 18746 --bind 127.0.0.1 --directory docs/demo
```

Boot a dedicated test simulator. The test signs out its current account. From app/ run `flutter pub get` and `flutter test -d <simulator-id> integration_test/lecture_test.dart`. Repeat on the other form factor. For the recorded runs we built the same test entry point with `flutter build ios --simulator --debug -t integration_test/lecture_test.dart`, installed and launched it via simctl and collected the Runner log. See [the recorded output](evidence.txt).

## Assertions

- Reject an empty login, create an account, sign out, request a reset and sign back in.
- Choose Chinese, import a lecture into DIMA, await transcription and check that the library stays visible on the tablet only.
- Select a sentence, pause and verify the playback position. Correct text and add a Chinese term.
- Align a PDF, open the viewer and follow the first section back to playback.
- Save and read an API key in the real Keychain or Keystore. With a model, write an outline, open the mind map and play a point. Confirm an exam date. Schedule a reminder, inspect the native queue, cancel from the UI and check the queue again.
- Filter by course, search in Chinese, switch to Italian, cancel deletion then confirm. Verify local audio and PDF removal and remote transcript and outline cleanup. Sign out.

## Remaining checks

Manually select files and cancel the system picker, verify alert authorization and refusal, observe timed delivery and complete a reset link. Check VoiceOver, rotation, iPad multitasking, zoom gestures and large text across all screens. Test a real model separately. Local tests do not establish production Firebase configuration, physical device signing or network consent. The course requires a live demonstration, which can use a simulator.

The iPhone initially reported an active SemanticsHandle at teardown even after unmounting the app. The final pointer-driven test leaves semantics activation to iOS (semanticsEnabled set to false in testWidgets). It does not assert accessibility behavior or establish the cause of the earlier warning.

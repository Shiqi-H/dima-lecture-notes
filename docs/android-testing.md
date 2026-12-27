# Android integration test

The same workflow as [iOS](ios-testing.md), on an Android emulator. Start the four servers listed there, then connect the emulator to them. From `app/`:

```sh
for port in 8000 8080 9099 18746; do adb reverse tcp:$port tcp:$port; done
flutter build apk --debug -t integration_test/lecture_test.dart --dart-define=DEV_HOST=127.0.0.1
adb install -r -g build/app/outputs/flutter-apk/app-debug.apk
adb logcat -c
adb shell am start -n it.polimi.dima.lecture_notes/.MainActivity
adb logcat -s flutter
```

`-g` grants the notification permission, which the test needs. The test ends with `All tests passed!`.

- **Video instead of audio:** add `--dart-define=RECORDING=mp4` and put a `widgets.mp4` in `docs/demo`.
- **Port 8080 already used** (for example by GeoServer): run the Firestore emulator on another port and use `adb reverse tcp:8080 tcp:<port>`. On iOS pass `--dart-define=FIRESTORE_PORT=<port>`.

The test replaces the file picker. Check by hand that a recording can be chosen from Downloads.

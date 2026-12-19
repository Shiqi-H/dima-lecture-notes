// Placeholder for the local Firebase emulators, see ../README.md.
// `flutterfire configure` replaces this file with the options of the real
// project.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => const FirebaseOptions(
    apiKey: 'demo-key',
    appId: '1:1234567890:android:1234567890abcdef',
    messagingSenderId: '1234567890',
    projectId: 'demo-dima-lecture-notes',
  );
}

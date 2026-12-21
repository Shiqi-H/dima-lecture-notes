import 'package:flutter/foundation.dart';
// Placeholder for the local Firebase emulators, see ../README.md.
// `flutterfire configure` replaces this file with the options of the real
// project.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => FirebaseOptions(
    // Emulator only. Firebase Installations on iOS checks the key's shape.
    apiKey: 'Ademodemodemodemodemodemodemodemodemo00',
    iosBundleId: 'it.polimi.dima.lectureNotes',
    appId: defaultTargetPlatform == TargetPlatform.iOS
        ? '1:1234567890:ios:1234567890abcdef'
        : '1:1234567890:android:1234567890abcdef',
    messagingSenderId: '1234567890',
    projectId: 'demo-dima-lecture-notes',
  );
}

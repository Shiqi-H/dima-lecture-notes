import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'utils/local_host.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // flutter run --dart-define=FIREBASE_EMULATOR=true
  if (const bool.fromEnvironment('FIREBASE_EMULATOR')) {
    await FirebaseAuth.instance.useAuthEmulator(localHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(localHost, 8080);
  }

  runApp(const ProviderScope(child: LectureNotesApp()));
}

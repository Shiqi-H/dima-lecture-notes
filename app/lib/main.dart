import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  // TODO: Firebase.initializeApp() once we run `flutterfire configure`
  runApp(const ProviderScope(child: LectureNotesApp()));
}

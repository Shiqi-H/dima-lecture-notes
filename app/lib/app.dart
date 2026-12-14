import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/glossary_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lecture_screen.dart';

GoRouter createRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
      routes: [
        GoRoute(
          path: 'lecture/:id',
          builder: (context, state) =>
              LectureScreen(lectureId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'glossary/:course',
          builder: (context, state) =>
              GlossaryScreen(course: state.pathParameters['course']!),
        ),
      ],
    ),
  ],
);

class LectureNotesApp extends StatefulWidget {
  const LectureNotesApp({super.key});

  @override
  State<LectureNotesApp> createState() => _LectureNotesAppState();
}

class _LectureNotesAppState extends State<LectureNotesApp> {
  // one router per app instance (a global one leaked state between tests)
  final _router = createRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Lecture Notes',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      routerConfig: _router,
    );
  }
}

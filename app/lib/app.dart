import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'providers/user_providers.dart';
import 'screens/glossary_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lecture_screen.dart';
import 'screens/login_screen.dart';
import 'screens/settings_screen.dart';

/// Shows the login page whenever [userId] is null.
GoRouter createRouter(ValueNotifier<String?> userId) => GoRouter(
  refreshListenable: userId,
  redirect: (context, state) {
    final atLogin = state.matchedLocation == '/login';
    if (userId.value == null) return atLogin ? null : '/login';
    return atLogin ? '/' : null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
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
          path: 'settings',
          builder: (context, state) => const SettingsScreen(),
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

ThemeData lectureTheme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff00685c),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: brightness == Brightness.light
        ? const Color(0xfff6f7f2)
        : const Color(0xff101b19),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    listTileTheme: ListTileThemeData(
      selectedTileColor: colors.secondaryContainer,
      iconColor: colors.primary,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
    ),
  );
}

class LectureNotesApp extends ConsumerStatefulWidget {
  const LectureNotesApp({super.key});

  @override
  ConsumerState<LectureNotesApp> createState() => _LectureNotesAppState();
}

class _LectureNotesAppState extends ConsumerState<LectureNotesApp> {
  late final _userId = ValueNotifier(ref.read(userIdProvider));
  // one router per app instance (a global one leaked state between tests)
  late final _router = createRouter(_userId);

  @override
  void initState() {
    super.initState();
    ref.listenManual(userIdProvider, (_, id) => _userId.value = id);
  }

  @override
  void dispose() {
    _router.dispose();
    _userId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Lecture Notes',
      debugShowCheckedModeBanner: false,
      theme: lectureTheme(Brightness.light),
      darkTheme: lectureTheme(Brightness.dark),
      routerConfig: _router,
    );
  }
}

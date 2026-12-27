import '../models/language.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lecture.dart';
import '../providers/lecture_providers.dart';
import '../providers/user_providers.dart';
import '../utils/breakpoints.dart';
import '../widgets/import_dialog.dart';
import '../widgets/lecture_tile.dart';
import 'lecture_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();

  const HomeScreen({super.key});
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? filter;

  /// Tablets show the lecture in the right pane, phones on its own page.
  void _open(BuildContext context, WidgetRef ref, String lectureId) {
    if (MediaQuery.sizeOf(context).width >= kTabletBreakpoint) {
      ref.read(selectedLectureIdProvider.notifier).select(lectureId);
    } else {
      context.go('/lecture/$lectureId');
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final storage = ref.read(recordingStorageProvider);
    try {
      final recording = await storage.pick();
      if (recording == null || !context.mounted) return;

      final lastLecture = ref.read(lecturesProvider).value?.firstOrNull;
      final details = await showDialog<LectureDetails>(
        context: context,
        builder: (context) => ImportDialog(
          fileName: recording.fileName,
          course: filter ?? lastLecture?.course ?? '',
        ),
      );
      if (details == null || !context.mounted) return;

      final id = await ref
          .read(lectureActionsProvider)
          .import(recording, title: details.title, course: details.course);
      if (context.mounted) {
        setState(() => filter = null);
        _open(context, ref, id);
      }
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not import this recording')),
      );
    } finally {
      // also when the user cancels: a lecture can take hundreds of MB
      storage.clearPicked().ignore();
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Lecture lecture,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this lecture?'),
        content: Text(
          '"${lecture.title}", its recording and its transcript will be '
          'deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(lectureActionsProvider).delete(lecture.id);
  }

  @override
  Widget build(BuildContext context) {
    final lectures = ref.watch(lecturesProvider);
    final courses = ref.watch(coursesProvider);
    final selectedId = ref.watch(selectedLectureIdProvider);

    final active = courses.contains(filter) ? filter : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          active ?? 'My lectures',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: courses.isEmpty
            ? null
            : PopupMenuButton<String>(
                tooltip: 'Courses',
                icon: const Icon(Icons.menu_book_outlined),
                onSelected: (v) {
                  setState(() => filter = v.isEmpty ? null : v);
                  ref.read(selectedLectureIdProvider.notifier).select(null);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: '', child: Text('All courses')),
                  for (final c in courses)
                    PopupMenuItem(value: c, child: Text(c)),
                ],
              ),
        actions: [
          if (courses.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.translate),
              tooltip: 'Glossary',
              onSelected: (course) =>
                  context.go('/glossary/${Uri.encodeComponent(course)}'),
              itemBuilder: (context) => [
                for (final course in courses)
                  PopupMenuItem(value: course, child: Text('$course glossary')),
              ],
            ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => SimpleDialog(
                title: const Text('Translation language'),
                children: [
                  for (final l in Language.values)
                    SimpleDialogOption(
                      onPressed: () {
                        ref
                            .read(userRepositoryProvider)
                            ?.saveTranslationLanguage(l);
                        Navigator.pop(ctx);
                      },
                      child: Text(l.label),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: () => ref.read(authServiceProvider).signOut(),
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _import(context, ref),
        tooltip: 'Import recording',
        child: const Icon(Icons.add),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= kTabletBreakpoint;

          final list = switch (lectures) {
            AsyncValue(:final value?) when value.isEmpty => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No lectures yet. Tap + to import a recording.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            AsyncValue(:final value?) => ListView(
              // don't hide the last lecture behind the button
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 8),
                  child: Text(
                    active == null
                        ? '${value.length} ${value.length == 1 ? "recording" : "recordings"} · ${courses.length} ${courses.length == 1 ? "course" : "courses"}'
                        : 'Recordings in $active',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                for (final l in value)
                  if (active == null || l.course == active)
                    LectureTile(
                      key: ValueKey(l.id),
                      lecture: l,
                      selected: isTablet && l.id == selectedId,
                      onTap: () => _open(context, ref, l.id),
                      onDelete: () => _delete(context, ref, l),
                    ),
              ],
            ),
            AsyncError() => const Center(
              child: Text('Could not load your lectures'),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          };

          if (!isTablet) return list;

          // Tablet: list on the left, lecture on the right
          return Row(
            children: [
              SizedBox(width: 320, child: list),
              const VerticalDivider(width: 1),
              Expanded(
                child: selectedId == null
                    ? const Center(child: Text('Select a lecture'))
                    : LectureView(
                        // start from scratch for every lecture
                        key: ValueKey(selectedId),
                        lectureId: selectedId,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

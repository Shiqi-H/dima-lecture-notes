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

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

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
    try {
      final recording = await ref.read(recordingStorageProvider).pick();
      if (recording == null || !context.mounted) return;

      final lastLecture = ref.read(lecturesProvider).value?.firstOrNull;
      final details = await showDialog<LectureDetails>(
        context: context,
        builder: (context) => ImportDialog(
          fileName: recording.fileName,
          course: lastLecture?.course ?? '',
        ),
      );
      if (details == null || !context.mounted) return;

      final id = await ref
          .read(lectureActionsProvider)
          .import(recording, title: details.title, course: details.course);
      if (context.mounted) _open(context, ref, id);
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not import this recording')),
      );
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
  Widget build(BuildContext context, WidgetRef ref) {
    final lectures = ref.watch(lecturesProvider);
    final courses = ref.watch(coursesProvider);
    final selectedId = ref.watch(selectedLectureIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My lectures'),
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
                for (final l in value)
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

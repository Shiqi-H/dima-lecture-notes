import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lecture.dart';
import '../providers/lecture_providers.dart';
import '../providers/transcription_providers.dart';
import '../utils/breakpoints.dart';
import '../widgets/import_dialog.dart';
import '../widgets/lecture_tile.dart';
import 'lecture_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Tablets show the lecture in the right pane, phones on its own page.
  void _open(BuildContext context, WidgetRef ref, Lecture lecture) {
    if (MediaQuery.sizeOf(context).width >= kTabletBreakpoint) {
      ref.read(selectedLectureIdProvider.notifier).select(lecture.id);
    } else {
      context.go('/lecture/${lecture.id}');
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final recording = await ref.read(recordingImporterProvider).pick();
      if (recording == null || !context.mounted) return;

      final details = await showDialog<LectureDetails>(
        context: context,
        builder: (context) => ImportDialog(
          fileName: recording.fileName,
          course: ref.read(lecturesProvider).lastOrNull?.course ?? '',
        ),
      );
      if (details == null || !context.mounted) return;

      final lecture = await ref
          .read(lecturesProvider.notifier)
          .addRecording(
            recording,
            title: details.title,
            course: details.course,
          );
      if (!context.mounted) return;
      ref.read(transcriptionProvider(lecture.id).notifier).start();
      _open(context, ref, lecture);
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not import this recording')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lectures = ref.watch(lecturesProvider);
    final selectedId = ref.watch(selectedLectureIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My lectures'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate),
            tooltip: 'Glossary',
            onSelected: (course) =>
                context.go('/glossary/${Uri.encodeComponent(course)}'),
            itemBuilder: (context) => [
              for (final course in {for (final l in lectures) l.course})
                PopupMenuItem(value: course, child: Text('$course glossary')),
            ],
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

          final list = ListView(
            children: [
              for (final l in lectures)
                LectureTile(
                  lecture: l,
                  selected: isTablet && l.id == selectedId,
                  onTap: () => _open(context, ref, l),
                ),
            ],
          );

          if (!isTablet) return list;

          // Tablet: list on the left, lecture on the right
          return Row(
            children: [
              SizedBox(width: 320, child: list),
              const VerticalDivider(width: 1),
              Expanded(
                child: selectedId == null
                    ? const Center(child: Text('Select a lecture'))
                    : LectureView(lectureId: selectedId),
              ),
            ],
          );
        },
      ),
    );
  }
}

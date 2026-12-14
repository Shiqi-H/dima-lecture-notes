import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/lecture_providers.dart';
import '../utils/breakpoints.dart';
import '../widgets/lecture_tile.dart';
import 'lecture_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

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
        onPressed: () {}, // TODO: import recording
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
                  onTap: () {
                    if (isTablet) {
                      ref.read(selectedLectureIdProvider.notifier).select(l.id);
                    } else {
                      context.go('/lecture/${l.id}');
                    }
                  },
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

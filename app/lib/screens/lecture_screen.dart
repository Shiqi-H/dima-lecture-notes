import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/lecture_providers.dart';

/// Full-screen page used on phones.
class LectureScreen extends ConsumerWidget {
  const LectureScreen({super.key, required this.lectureId});

  final String lectureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lecture = ref.watch(lectureByIdProvider(lectureId));
    return Scaffold(
      appBar: AppBar(title: Text(lecture?.title ?? 'Lecture')),
      body: LectureView(lectureId: lectureId),
    );
  }
}

/// The actual content, shared between phone page and tablet right pane.
class LectureView extends ConsumerWidget {
  const LectureView({super.key, required this.lectureId});

  final String lectureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lecture = ref.watch(lectureByIdProvider(lectureId));
    if (lecture == null) {
      return const Center(child: Text('Lecture not found'));
    }
    // TODO: player + transcript (tap sentence to seek), glossary, slides
    return Center(child: Text('Transcript of "${lecture.title}" goes here'));
  }
}

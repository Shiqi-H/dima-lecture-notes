import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/lecture_providers.dart';
import '../providers/transcription_providers.dart';
import '../widgets/player_bar.dart';
import '../widgets/transcript_view.dart';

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
    final audioPath = lecture.audioPath;
    if (audioPath == null) {
      return const Center(child: Text('This lecture has no recording'));
    }
    return SafeArea(
      top: false,
      child: Column(
        children: [
          PlayerBar(audioPath: audioPath),
          const Divider(height: 1),
          Expanded(
            child: _Transcription(lectureId: lectureId, audioPath: audioPath),
          ),
        ],
      ),
    );
  }
}

class _Transcription extends ConsumerWidget {
  const _Transcription({required this.lectureId, required this.audioPath});

  final String lectureId;
  final String audioPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transcriptionProvider(lectureId));
    final start = ref.read(transcriptionProvider(lectureId).notifier).start;

    return switch (state) {
      TranscriptionDone(:final transcript) => TranscriptView(
        transcript: transcript,
        audioPath: audioPath,
      ),
      TranscriptionRunning(:final progress) => _Message(
        text: progress == null
            ? 'Preparing the transcription…'
            : 'Transcribing… ${(progress * 100).round()}%',
        child: LinearProgressIndicator(value: progress),
      ),
      TranscriptionNotStarted() => _Message(
        text: 'Not transcribed yet',
        child: FilledButton(onPressed: start, child: const Text('Transcribe')),
      ),
      TranscriptionFailed(:final message) => _Message(
        text: message,
        child: FilledButton(onPressed: start, child: const Text('Try again')),
      ),
    };
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.child});

  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

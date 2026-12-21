import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/lecture_providers.dart';
import '../providers/transcription_providers.dart';
import '../widgets/player_bar.dart';
import '../widgets/study_view.dart';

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
    final audio = ref.watch(audioPathProvider(lectureId));
    if (ref.watch(lecturesProvider).isLoading || audio.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ref.watch(lectureByIdProvider(lectureId)) == null) {
      return const Center(child: Text('Lecture not found'));
    }
    final audioPath = audio.value;
    return SafeArea(
      top: false,
      child: Column(
        children: [
          if (audioPath == null)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('The recording is on another device'),
            )
          else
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
  final String? audioPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(transcriptProvider(lectureId));
    final state = ref.watch(transcriptionProvider(lectureId));
    // only possible on the device that has the recording
    final start = audioPath == null
        ? null
        : ref.read(transcriptionProvider(lectureId).notifier).start;

    if (saved.value case final transcript?) {
      return StudyView(
        id: lectureId,
        transcript: transcript,
        audioPath: audioPath,
      );
    }
    return switch (state) {
      TranscriptionDone(:final transcript) => StudyView(
        id: lectureId,
        transcript: transcript,
        audioPath: audioPath,
      ),
      TranscriptionRunning(:final progress) => _Message(
        text: progress == null
            ? 'Preparing the transcription…'
            : 'Transcribing… ${(progress * 100).round()}%',
        child: LinearProgressIndicator(value: progress),
      ),
      TranscriptionNotStarted() when saved.isLoading => const Center(
        child: CircularProgressIndicator(),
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

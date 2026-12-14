import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transcript.dart';
import '../models/transcription_job.dart';
import '../services/processing_api.dart';
import 'lecture_providers.dart';

final processingApiProvider = Provider((ref) => ProcessingApi());

sealed class TranscriptionState {
  const TranscriptionState();
}

class TranscriptionNotStarted extends TranscriptionState {
  const TranscriptionNotStarted();
}

class TranscriptionRunning extends TranscriptionState {
  const TranscriptionRunning(this.progress);

  /// From 0 to 1, null while uploading or waiting.
  final double? progress;
}

class TranscriptionDone extends TranscriptionState {
  const TranscriptionDone(this.transcript);

  final Transcript transcript;
}

class TranscriptionFailed extends TranscriptionState {
  const TranscriptionFailed(this.message);

  final String message;
}

/// Uploads the recording of a lecture and follows its transcription.
class TranscriptionNotifier extends Notifier<TranscriptionState> {
  TranscriptionNotifier(this.lectureId);

  static const pollInterval = Duration(seconds: 1);

  /// How many times in a row we may fail to reach the server while waiting.
  static const maxFailures = 5;

  final String lectureId;

  @override
  TranscriptionState build() => const TranscriptionNotStarted();

  Future<void> start() async {
    final audioPath = ref.read(lectureByIdProvider(lectureId))?.audioPath;
    if (audioPath == null || state is TranscriptionRunning) return;

    state = const TranscriptionRunning(null);
    final api = ref.read(processingApiProvider);
    try {
      final id = await api.createJob(audioPath);
      var failures = 0;
      while (ref.mounted) {
        try {
          final job = await api.getJob(id);
          failures = 0;
          if (!ref.mounted) return;
          state = _stateOf(job);
          if (state is! TranscriptionRunning) return;
        } on Exception {
          if (++failures == maxFailures) rethrow;
        }
        await Future<void>.delayed(pollInterval);
      }
    } on Exception {
      if (!ref.mounted) return;
      state = const TranscriptionFailed(
        'Could not reach the transcription service',
      );
    }
  }

  TranscriptionState _stateOf(TranscriptionJob job) => switch (job.status) {
    JobStatus.queued => const TranscriptionRunning(null),
    JobStatus.processing => TranscriptionRunning(job.progress),
    JobStatus.done => TranscriptionDone(job.transcript!),
    JobStatus.failed => TranscriptionFailed(job.error ?? 'Unknown error'),
  };
}

final transcriptionProvider =
    NotifierProvider.family<TranscriptionNotifier, TranscriptionState, String>(
      TranscriptionNotifier.new,
    );

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lecture.dart';
import '../models/transcript.dart';
import '../models/transcription_job.dart';
import '../services/processing_api.dart';
import 'glossary_providers.dart';
import 'lecture_providers.dart';
import 'user_providers.dart';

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

/// Uploads the recording of a lecture, follows its transcription and saves the
/// result.
class TranscriptionNotifier extends Notifier<TranscriptionState> {
  TranscriptionNotifier(this.lectureId);

  static const pollInterval = Duration(seconds: 1);

  /// How many times in a row we may fail to reach the server while waiting.
  static const maxFailures = 5;

  final String lectureId;

  @override
  TranscriptionState build() {
    // the app was closed during the transcription: go on following it
    if (_lecture?.jobId != null) {
      Future.microtask(_run);
      return const TranscriptionRunning(null);
    }
    return const TranscriptionNotStarted();
  }

  /// Null if it was deleted.
  Lecture? get _lecture => ref.read(lectureByIdProvider(lectureId));

  /// [course] is needed right after an import, when the new lecture may not be
  /// loaded yet. It chooses the glossary sent with the recording.
  Future<void> start({String? course}) async {
    if (state is TranscriptionRunning) return;
    state = const TranscriptionRunning(null);
    await _run(course: course);
  }

  Future<void> _run({String? course}) async {
    if (!ref.mounted) return;
    final api = ref.read(processingApiProvider);
    // the user could sign out in the meantime
    final repository = ref.read(userRepositoryProvider);
    try {
      var jobId = _lecture?.jobId;
      if (jobId == null) {
        final storage = ref.read(recordingStorageProvider);
        course ??= _lecture?.course;
        final terms = [
          if (course != null)
            for (final t in ref.read(courseGlossaryProvider(course)))
              t.original.term,
        ];
        jobId = await api.createJob(
          (await storage.find(lectureId))!,
          terms: terms,
        );
        if (!ref.mounted) return;
        repository?.saveJobId(lectureId, jobId).ignore();
      }

      var failures = 0;
      while (ref.mounted) {
        try {
          final job = await api.getJob(jobId);
          failures = 0;
          if (!ref.mounted) return;
          state = job == null
              ? const TranscriptionFailed('The transcription was interrupted')
              : _stateOf(job);
          if (state is! TranscriptionRunning) break;
        } on Exception {
          if (++failures == maxFailures) rethrow;
        }
        await Future<void>.delayed(pollInterval);
      }
      if (!ref.mounted) return;
      // these fail if the lecture was deleted in the meantime, which is fine
      switch (state) {
        case TranscriptionDone(:final transcript):
          repository?.saveTranscript(lectureId, transcript).ignore();
        case _:
          repository?.saveJobId(lectureId, null).ignore();
      }
    } on Exception {
      if (!ref.mounted) return;
      // the job id stays saved: trying again goes on from here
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

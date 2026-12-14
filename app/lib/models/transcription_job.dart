import 'transcript.dart';

/// Same names as in the backend.
enum JobStatus { queued, processing, done, failed }

/// A transcription running on our processing service.
class TranscriptionJob {
  const TranscriptionJob({
    required this.id,
    required this.status,
    this.progress = 0,
    this.error,
    this.transcript,
  });

  TranscriptionJob.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      status = JobStatus.values.byName(json['status'] as String),
      progress = (json['progress'] as num).toDouble(),
      error = json['error'] as String?,
      transcript = json['transcript'] == null
          ? null
          : Transcript.fromJson(json['transcript'] as Map<String, dynamic>);

  final String id;
  final JobStatus status;

  /// From 0 to 1.
  final double progress;
  final String? error;

  /// Only set when [status] is done.
  final Transcript? transcript;
}

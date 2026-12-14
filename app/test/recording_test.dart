import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/app.dart';
import 'package:lecture_notes/models/transcript.dart';
import 'package:lecture_notes/models/transcription_job.dart';
import 'package:lecture_notes/providers/lecture_providers.dart';
import 'package:lecture_notes/providers/player_providers.dart';
import 'package:lecture_notes/providers/transcription_providers.dart';
import 'package:lecture_notes/services/lecture_player.dart';
import 'package:lecture_notes/services/processing_api.dart';
import 'package:lecture_notes/services/recording_importer.dart';
import 'package:material_ui/material_ui.dart';

class FakeImporter extends RecordingImporter {
  PickedRecording? picked = PickedRecording(
    fileName: 'Lecture 3.final.m4a',
    read: () => const Stream.empty(),
  );
  bool saveFails = false;

  @override
  Future<PickedRecording?> pick() async => picked;

  @override
  Future<String> save(PickedRecording recording, {required String id}) async {
    if (saveFails) throw const FileSystemException('disk full');
    return '/recordings/$id';
  }
}

/// Answers with [replies] one after the other, repeating the last one.
/// A null reply means that the server cannot be reached.
class FakeApi extends ProcessingApi {
  FakeApi(this.replies);

  List<TranscriptionJob?> replies;
  int uploads = 0;

  @override
  Future<String> createJob(String audioPath) async {
    uploads++;
    return 'job';
  }

  @override
  Future<TranscriptionJob> getJob(String id) async {
    final reply = replies.length > 1 ? replies.removeAt(0) : replies.single;
    return reply ?? (throw const SocketException('unreachable'));
  }
}

class FakePlayer implements LecturePlayer {
  final positions = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  Duration? soughtTo;
  bool disposed = false;

  @override
  Future<Duration> load(String path) async => const Duration(seconds: 10);
  @override
  Stream<Duration> get position => positions.stream;
  @override
  Stream<bool> get playing => _playing.stream;
  @override
  void play() => _playing.add(true);
  @override
  void pause() => _playing.add(false);
  @override
  void seek(Duration position) {
    soughtTo = position;
    positions.add(position);
  }

  @override
  void dispose() => disposed = true;
}

const _done = TranscriptionJob(
  id: 'job',
  status: JobStatus.done,
  transcript: Transcript(
    language: 'en',
    sentences: [
      Sentence(
        start: Duration.zero,
        end: Duration(seconds: 2),
        text: 'Good morning.',
      ),
      Sentence(
        start: Duration(seconds: 3),
        end: Duration(seconds: 6),
        text: 'Today we talk about state.',
      ),
    ],
  ),
);

TranscriptionJob _processing(double progress) => TranscriptionJob(
  id: 'job',
  status: JobStatus.processing,
  progress: progress,
);

void main() {
  late FakeImporter importer;
  late FakePlayer player;

  setUp(() {
    importer = FakeImporter();
    player = FakePlayer();
  });

  Future<void> startApp(
    WidgetTester tester,
    FakeApi api, {
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recordingImporterProvider.overrideWithValue(importer),
          processingApiProvider.overrideWithValue(api),
          playerFactoryProvider.overrideWithValue(() => player),
        ],
        child: const LectureNotesApp(),
      ),
    );
  }

  /// Imports the recording. Does not wait for the transcription, because the
  /// progress bar never stops moving.
  Future<void> import(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Import recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  ListTile tile(WidgetTester tester, String text) =>
      tester.widget(find.widgetWithText(ListTile, text));

  testWidgets('import, transcribe, tap a sentence to jump there', (
    tester,
  ) async {
    await startApp(tester, FakeApi([_processing(0.4), _done]));
    await import(tester);

    expect(find.text('Lecture 3.final'), findsOneWidget, reason: 'page title');
    expect(find.text('Transcribing… 40%'), findsOneWidget);

    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pumpAndSettle();
    expect(find.text('0:00 / 0:10'), findsOneWidget);
    expect(tile(tester, 'Good morning.').selected, isTrue);

    await tester.tap(find.text('Today we talk about state.'));
    await tester.pumpAndSettle();
    expect(player.soughtTo, const Duration(seconds: 3));
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('0:03 / 0:10'), findsOneWidget);
    expect(tile(tester, 'Today we talk about state.').selected, isTrue);
    expect(tile(tester, 'Good morning.').selected, isFalse);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('leaving the page closes the player, the lecture stays', (
    tester,
  ) async {
    await startApp(tester, FakeApi([_done]));
    await import(tester);
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(player.disposed, isTrue);
    expect(find.text('Lecture 3.final'), findsOneWidget);

    player = FakePlayer();
    await tester.tap(find.text('Lecture 3.final'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget, reason: 'still there');
  });

  testWidgets('tablet: opens the new lecture in the right pane', (
    tester,
  ) async {
    await startApp(tester, FakeApi([_done]), size: const Size(1200, 800));
    await import(tester);
    await tester.pumpAndSettle();
    expect(find.text('My lectures'), findsOneWidget);
    expect(find.text('Good morning.'), findsOneWidget);
  });

  testWidgets('a failed transcription can be tried again', (tester) async {
    final api = FakeApi([
      const TranscriptionJob(
        id: 'job',
        status: JobStatus.failed,
        error: 'Could not transcribe this recording',
      ),
    ]);
    await startApp(tester, api);
    await import(tester);
    await tester.pumpAndSettle();
    expect(find.text('Could not transcribe this recording'), findsOneWidget);

    api.replies = [_done];
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(api.uploads, 2);
  });

  testWidgets('survives short connection problems', (tester) async {
    final api = FakeApi([null, null, _done]);
    await startApp(tester, api);
    await import(tester);
    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(api.uploads, 1);
  });

  testWidgets('gives up if the service cannot be reached', (tester) async {
    await startApp(tester, FakeApi([null]));
    await import(tester);
    for (var i = 0; i < TranscriptionNotifier.maxFailures; i++) {
      await tester.pump(TranscriptionNotifier.pollInterval);
    }
    await tester.pumpAndSettle();
    expect(
      find.text('Could not reach the transcription service'),
      findsOneWidget,
    );
  });

  testWidgets('title and course are required', (tester) async {
    await startApp(tester, FakeApi([_done]));
    await tester.tap(find.byTooltip('Import recording'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Course'), ' ');
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Lecture 3.final'), findsNothing);
  });

  testWidgets('choosing no file does nothing', (tester) async {
    importer.picked = null;
    await startApp(tester, FakeApi([_done]));
    await tester.tap(find.byTooltip('Import recording'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('tells the user if the file cannot be copied', (tester) async {
    importer.saveFails = true;
    await startApp(tester, FakeApi([_done]));
    await import(tester);
    await tester.pumpAndSettle();
    expect(find.text('Could not import this recording'), findsOneWidget);
    expect(find.text('My lectures'), findsOneWidget);
  });
}

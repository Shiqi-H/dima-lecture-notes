import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/models/transcription_job.dart';
import 'package:lecture_notes/providers/transcription_providers.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

TranscriptionJob _processing(double progress) => TranscriptionJob(
  id: 'job',
  status: JobStatus.processing,
  progress: progress,
);

void main() {
  late TestApp app;

  setUp(() async {
    app = TestApp();
    await app.repository.saveLecture(lecture('1'));
  });

  Future<void> startApp(WidgetTester tester, FakeApi api, {Size size = phone}) {
    app.api = api;
    return app.start(tester, size: size);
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
    await startApp(tester, FakeApi([_processing(0.4), doneJob]));
    await import(tester);

    expect(find.text('Lecture 3.final'), findsOneWidget, reason: 'page title');
    expect(find.text('Transcribing… 40%'), findsOneWidget);

    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pumpAndSettle();
    expect(find.text('0:00 / 0:10'), findsOneWidget);
    expect(tile(tester, 'Good morning.').selected, isTrue);

    await tester.tap(find.text('Today we talk about state.'));
    await tester.pumpAndSettle();
    expect(app.players.single.soughtTo, const Duration(seconds: 3));
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('0:03 / 0:10'), findsOneWidget);
    expect(tile(tester, 'Today we talk about state.').selected, isTrue);
    expect(tile(tester, 'Good morning.').selected, isFalse);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('sends the course glossary with the recording', (tester) async {
    final api = FakeApi([doneJob]);
    await startApp(tester, api);
    await import(tester);
    await tester.pumpAndSettle();
    expect(api.terms, containsAll(['Riverpod', 'Widget']));
  });

  testWidgets('leaving the page closes the player', (tester) async {
    await startApp(tester, FakeApi([doneJob]));
    await import(tester);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(app.players.single.disposed, isTrue);
  });

  testWidgets('everything is still there after starting the app again', (
    tester,
  ) async {
    final api = FakeApi([doneJob]);
    await startApp(tester, api);
    await import(tester);
    await tester.pumpAndSettle();

    await startApp(tester, api);
    await tester.tap(find.text('Lecture 3.final'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('0:00 / 0:10'), findsOneWidget);
    expect(api.uploads, 1);
  });

  testWidgets('follows a transcription started before closing the app', (
    tester,
  ) async {
    final api = FakeApi([_processing(0.2)]);
    await startApp(tester, api);
    await import(tester);
    expect(find.text('Transcribing… 20%'), findsOneWidget);

    await startApp(tester, api);
    api.replies = [_processing(0.8), doneJob];
    await tester.tap(find.text('Lecture 3.final'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Transcribing… 80%'), findsOneWidget);

    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(api.uploads, 1);
    final lectures = await tester.runAsync(
      () => app.repository.watchLectures().first,
    );
    expect(lectures!.map((l) => l.jobId), everyElement(isNull));
  });

  testWidgets('uploads again if the server forgot the transcription', (
    tester,
  ) async {
    final api = FakeApi([doneJob])..forgotten = true;
    await startApp(tester, api);
    await import(tester);
    await tester.pumpAndSettle();
    expect(find.text('The transcription was interrupted'), findsOneWidget);

    api.forgotten = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(api.uploads, 2);
  });

  testWidgets('a lecture deleted while transcribing leaves nothing behind', (
    tester,
  ) async {
    await startApp(tester, FakeApi([_processing(0.5), doneJob]), size: tablet);
    await import(tester);
    final id = app.storage.saved.single;
    await app.repository.deleteLecture(id);
    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pumpAndSettle();
    expect(await app.hasTranscript(tester, id), isFalse);
  });

  testWidgets('tablet: opens the new lecture in the right pane', (
    tester,
  ) async {
    await startApp(tester, FakeApi([doneJob]), size: tablet);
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

    api.replies = [doneJob];
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(api.uploads, 2);
  });

  testWidgets('survives short connection problems', (tester) async {
    final api = FakeApi([null, null, doneJob]);
    await startApp(tester, api);
    await import(tester);
    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pump(TranscriptionNotifier.pollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(api.uploads, 1);
  });

  testWidgets('gives up if the service cannot be reached', (tester) async {
    final api = FakeApi([null]);
    await startApp(tester, api);
    await import(tester);
    for (var i = 0; i < TranscriptionNotifier.maxFailures; i++) {
      await tester.pump(TranscriptionNotifier.pollInterval);
    }
    await tester.pumpAndSettle();
    expect(
      find.text('Could not reach the transcription service'),
      findsOneWidget,
    );

    api.replies = [doneJob];
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(api.uploads, 1, reason: 'the server still has the recording');
  });

  testWidgets('the copy of the file picker is deleted after the import', (
    tester,
  ) async {
    await startApp(tester, FakeApi([doneJob]));
    await tester.tap(find.byTooltip('Import recording'));
    await tester.pumpAndSettle();
    expect(app.storage.cleared, 0); // still needed
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(app.storage.saved, hasLength(1));
    expect(app.storage.cleared, 1);
  });

  testWidgets('title and course are required', (tester) async {
    await startApp(tester, FakeApi([doneJob]));
    await tester.tap(find.byTooltip('Import recording'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Course'), ' ');
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Lecture 3.final'), findsNothing);
    expect(app.storage.cleared, 1);
  });

  testWidgets('choosing no file does nothing', (tester) async {
    app.storage.picked = null;
    await startApp(tester, FakeApi([doneJob]));
    await tester.tap(find.byTooltip('Import recording'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('tells the user if the file cannot be copied', (tester) async {
    app.storage.saveFails = true;
    await startApp(tester, FakeApi([doneJob]));
    await import(tester);
    await tester.pumpAndSettle();
    expect(find.text('Could not import this recording'), findsOneWidget);
    expect(find.text('My lectures'), findsOneWidget);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/widgets/lecture_tile.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  late TestApp app;

  setUp(() async {
    app = TestApp();
    await app.repository.saveLecture(lecture('1', day: 1));
    await app.repository.saveLecture(lecture('2', day: 8));
    await app.repository.saveTranscript('1', transcript);
    app.storage.saved.addAll(['1', '2']);
  });

  testWidgets('lists the lectures, newest first', (tester) async {
    await app.start(tester);
    final tiles = tester.widgetList<LectureTile>(find.byType(LectureTile));
    expect(tiles.map((t) => t.lecture.id), ['2', '1']);
    expect(find.text('DIMA · 8/10/2026'), findsOneWidget);
  });

  testWidgets('phone: tap a lecture opens its page', (tester) async {
    await app.start(tester);
    await tester.tap(find.text('Lecture 1'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('My lectures'), findsNothing);
  });

  testWidgets('tablet: shows two panes', (tester) async {
    await app.start(tester, size: tablet);
    expect(find.text('Select a lecture'), findsOneWidget);

    await tester.tap(find.text('Lecture 1'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('My lectures'), findsOneWidget); // still on home

    await tester.tap(find.text('Lecture 2'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsNothing);
    expect(find.text('Not transcribed yet'), findsOneWidget);
  });

  testWidgets('without lectures it explains what to do', (tester) async {
    await app.repository.deleteLecture('1');
    await app.repository.deleteLecture('2');
    await app.start(tester);
    expect(find.textContaining('No lectures yet'), findsOneWidget);
    expect(find.byTooltip('Glossary'), findsNothing);
  });

  testWidgets('a lecture can be deleted, after asking', (tester) async {
    await app.start(tester, size: tablet);
    await tester.tap(find.text('Lecture 1'));
    await tester.pumpAndSettle();

    final delete = find.descendant(
      of: find.widgetWithText(LectureTile, 'Lecture 1'),
      matching: find.byTooltip('Delete'),
    );
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Lecture 1'), findsOneWidget);

    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Lecture 1'), findsNothing);
    expect(find.text('Lecture 2'), findsOneWidget);
    expect(find.text('Select a lecture'), findsOneWidget);
    expect(app.storage.saved, {'2'});
    expect(await app.hasTranscript(tester, '1'), isFalse);
  });

  testWidgets('a lecture imported on another device can still be read', (
    tester,
  ) async {
    app.storage.saved.clear();
    await app.start(tester);
    await tester.tap(find.text('Lecture 1'));
    await tester.pumpAndSettle();
    expect(find.text('The recording is on another device'), findsOneWidget);
    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.byTooltip('Play'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lecture 2'));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Transcribe'),
    );
    expect(button.onPressed, isNull);
  });
}

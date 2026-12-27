import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/models/transcript.dart';

import 'helpers.dart';

/// One sentence every 5 seconds, some of them several lines long.
final _long = Transcript(
  language: 'en',
  sentences: [
    for (var i = 0; i < 500; i++)
      Sentence(
        start: Duration(seconds: 5 * i),
        end: Duration(seconds: 5 * i + 4),
        text: 'Sentence $i.${' More words.' * (i % 7 * 5)}',
      ),
  ],
);

void main() {
  Future<TestApp> open(WidgetTester tester) async {
    final app = TestApp();
    await app.repository.saveLecture(lecture('x'));
    await app.repository.saveTranscript('x', _long);
    app.storage.saved.add('x');
    await app.start(tester);
    await tester.tap(find.text('Lecture x'));
    await tester.pumpAndSettle();
    return app;
  }

  Finder sentence(int i) => find.textContaining('Sentence $i.').hitTestable();
  final follow = find.text('Follow recording');

  Future<void> playAt(WidgetTester tester, TestApp app, int i) async {
    app.players.last.seek(Duration(seconds: 5 * i + 1));
    await tester.pumpAndSettle();
  }

  testWidgets('the transcript follows the recording', (tester) async {
    final app = await open(tester);
    await playAt(tester, app, 400);
    expect(sentence(400), findsOneWidget);
    for (var i = 401; i < 412; i++) {
      await playAt(tester, app, i);
      expect(sentence(i), findsOneWidget);
    }
    expect(follow, findsNothing);
  });

  testWidgets('it stops when the user scrolls, until they ask', (tester) async {
    final app = await open(tester);
    await playAt(tester, app, 100);
    await tester.drag(sentence(100), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(sentence(100), findsNothing);

    await playAt(tester, app, 101);
    expect(sentence(101), findsNothing);
    await tester.tap(follow);
    await tester.pumpAndSettle();
    expect(sentence(101), findsOneWidget);
    expect(follow, findsNothing);
  });

  testWidgets('jumping in the recording follows it again', (tester) async {
    final app = await open(tester);
    await playAt(tester, app, 100);
    await tester.drag(sentence(100), const Offset(0, -3000));
    await tester.pumpAndSettle();
    await playAt(tester, app, 300);
    expect(sentence(300), findsOneWidget);
    expect(follow, findsNothing);
  });

  testWidgets('it is still there when coming back from another tab', (
    tester,
  ) async {
    final app = await open(tester);
    await playAt(tester, app, 250);
    for (final tab in ['Outline', 'Transcript']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }
    expect(sentence(250), findsOneWidget);
  });
}

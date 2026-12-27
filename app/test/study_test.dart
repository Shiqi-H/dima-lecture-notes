import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lecture_notes/models/glossary_term.dart';
import 'package:lecture_notes/models/language.dart';
import 'package:lecture_notes/models/study.dart';
import 'package:lecture_notes/models/transcript.dart';
import 'package:lecture_notes/providers/glossary_providers.dart';
import 'package:lecture_notes/providers/user_providers.dart';
import 'package:lecture_notes/services/processing_api.dart';
import 'package:lecture_notes/services/user_repository.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

class _NoStudyApi extends FakeApi {
  _NoStudyApi(super.replies);

  @override
  Future<List<Data>> study(
    Transcript transcript,
    String language, {
    File? pdf,
  }) => throw const SocketException('unreachable');
}

/// Saves locally, but the server never confirms, as without internet.
class OfflineRepository extends UserRepository {
  OfflineRepository(super.db, super.userId);

  @override
  Future<void> saveStudy(String id, Data patch) {
    super.saveStudy(id, patch).ignore();
    return Completer<void>().future;
  }
}

void main() {
  test('new questions do not inherit the progress of the old ones', () {
    final study = {
      'cards': [
        {'index': 0, 'question': 'What is a widget?'},
        {'index': 1, 'question': 'What is state?'},
      ],
      'model_q0': {'stage': 3, 'due': 1},
      'model_q1': {'stage': 4, 'due': 1},
      'local_q0': {'stage': 1, 'due': 1},
    };
    expect(
      staleProgress(study, [
        {'index': 0, 'question': 'What is a widget?'},
        {'index': 1, 'question': 'Who changes the state?'},
      ]),
      {'model_q1': null},
    );
  });
  testWidgets('cards can be generated without internet', (t) async {
    final app = TestApp()..api = _NoStudyApi([doneJob]);
    await app.repository.saveLecture(lecture('x'));
    await app.repository.saveTranscript('x', transcript);
    await app.start(
      t,
      overrides: [
        userRepositoryProvider.overrideWithValue(
          OfflineRepository(app.db, 'ada@polimi.it'),
        ),
        translationLanguageProvider.overrideWithValue(Language.italian),
      ],
    );
    await t.tap(find.text('Lecture x'));
    await t.pumpAndSettle();
    await t.tap(find.text('Review'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Generate questions and terms'));
    await t.tap(find.text('Generate questions and terms'));
    // not pumpAndSettle: a progress bar that never stops would time out
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      find.text('What does “State” mean in this lecture?'),
      findsOneWidget,
    );
  });

  test('exam cap, retry and uncapped intervals', () {
    final now = DateTime(2026, 12, 10);
    final first = Review.grade(null, true, now, null);
    expect(first.due, DateTime(2026, 12, 11));
    expect(
      Review.grade(first, true, now, DateTime(2026, 12, 13)).due,
      DateTime(2026, 12, 12),
    );
    expect(
      Review.grade(first, true, now, DateTime(2026, 12, 20)).due,
      DateTime(2026, 12, 13),
    );
    expect(Review.grade(first, true, now, now).due, DateTime(2026, 12, 13));
    expect(
      Review.grade(first, false, now, null).due,
      now.add(const Duration(minutes: 10)),
    );
    expect(Review.read(first.toJson())!.stage, 1);
  });
  test('twelve questions span a long lecture', () {
    final result = Question.generate(
      Transcript(
        language: 'en',
        sentences: List.filled(90, transcript.sentences.last),
      ),
      ['state'],
    );
    expect(result.length, 12);
    expect(result.first.index, 0);
    expect(result.last.index, 89);
    expect(result.first.prompt, contains('_____'));
  });
  test('term translations merge and remain scoped to one account', () async {
    final app = TestApp();
    for (final l in [Language.italian, Language.chinese]) {
      await app.repository.saveTerm(
        'A/B',
        const TermText('Loop', 'Repeat'),
        Language.english,
        l,
        TermText(l.code, 'meaning'),
      );
    }
    expect(
      (await app.repository.watchTerms().first).single.translations.length,
      2,
    );
    expect(await UserRepository(app.db, 'other').watchTerms().first, isEmpty);
  });
  test('model data must refer to a real sentence and matching term', () async {
    Future<List<Data>> fetch(int i, String term) => ProcessingApi(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'items': [
              {
                'index': i,
                'term': term,
                'translation': 'stato',
                'definition': 'dati',
                'question': 'What?',
                'answer': 'state',
              },
            ],
          }),
          200,
        ),
      ),
    ).study(transcript, 'it');
    expect((await fetch(1, 'state')).single['translation'], 'stato');
    await expectLater(fetch(2, 'state'), throwsFormatException);
    await expectLater(fetch(0, 'invented'), throwsFormatException);
  });

  Future<TestApp> open(WidgetTester t, {Size size = phone}) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final app = TestApp();
    await app.repository.saveLecture(lecture('x'));
    await app.repository.saveTranscript('x', transcript);
    await app.start(t, size: size);
    await t.tap(find.text('Lecture x'));
    await t.pumpAndSettle();
    return app;
  }

  testWidgets('iPhone review progress is persistent and removed on deletion', (
    t,
  ) async {
    final app = await open(t);
    await t.tap(find.text('Review'));
    await t.pumpAndSettle();
    await t.tap(find.text('Show answer'));
    await t.pumpAndSettle();
    await t.tap(find.text('Got it'));
    await t.pumpAndSettle();
    expect(find.text('1 due · 2 cards'), findsOneWidget);
    expect(
      (await t.runAsync(
        () => app.repository.watchStudy('x').first,
      ))!['local_q0']['stage'],
      1,
    );
    await app.repository.deleteLecture('x');
    expect(
      await t.runAsync(() => app.repository.watchStudy('x').first),
      isEmpty,
    );
    await t.pumpAndSettle();
  });
  testWidgets('iPad shows matched and unmatched slide sections', (t) async {
    final app = await open(t, size: tablet);
    await app.repository.saveStudy('x', {
      'filename': 'Intro.pdf',
      'pages': [
        {'index': 0, 'title': 'Welcome'},
        {'index': null, 'title': 'Extra'},
      ],
    });
    await t.tap(find.text('Notes'));
    await t.pumpAndSettle();
    expect(find.text('Unmatched slides'), findsOneWidget);
    await t.tap(find.text('p1 · Welcome'));
    await t.pumpAndSettle();
    expect(find.text('Today we talk about state.'), findsOneWidget);
    expect(find.text('My lectures'), findsOneWidget);
  });
  testWidgets('small iPhone with 200 percent text can review', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await open(t, size: const Size(375, 667));
    await t.ensureVisible(find.text('Review'));
    await t.pumpAndSettle();
    await t.tap(find.text('Review'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Show answer'));
    await t.pumpAndSettle();
    await t.tap(find.text('Show answer'));
    await t.pumpAndSettle();
    expect(find.text('Again'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

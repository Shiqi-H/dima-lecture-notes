import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/models/glossary_term.dart';
import 'package:lecture_notes/models/language.dart';
import 'package:lecture_notes/services/user_repository.dart';

import 'helpers.dart';

void main() {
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

  testWidgets('iPad shows matched and unmatched slide sections', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final app = TestApp();
    await app.repository.saveLecture(lecture('x'));
    await app.repository.saveTranscript('x', transcript);
    await app.start(t, size: tablet);
    await t.tap(find.text('Lecture x'));
    await t.pumpAndSettle();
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
    debugDefaultTargetPlatformOverride = null;
  });
}

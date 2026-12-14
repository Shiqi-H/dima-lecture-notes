import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/app.dart';
import 'package:lecture_notes/models/glossary_term.dart';
import 'package:lecture_notes/models/language.dart';
import 'package:lecture_notes/models/lecture.dart';
import 'package:lecture_notes/providers/glossary_providers.dart';
import 'package:lecture_notes/providers/lecture_providers.dart';
import 'package:lecture_notes/widgets/glossary_card.dart';
import 'package:material_ui/material_ui.dart';

const _stateTerm = GlossaryTerm(
  id: 's',
  course: 'DIMA',
  original: TermText('State', 'Data that can change.'),
  translations: {
    Language.italian: TermText('Stato', 'Dati che possono cambiare.'),
    Language.chinese: TermText('状态', '可能变化的数据。'),
  },
);
const _isolateTerm = GlossaryTerm(
  id: 'i',
  course: 'DIMA',
  original: TermText('Isolate', 'Worker with its own memory.'),
  translations: {Language.chinese: TermText('隔离区', '拥有独立内存。')},
);

/// From a course taught in Italian.
const _pointerTerm = GlossaryTerm(
  id: 'p',
  course: 'C++ / OOP',
  lectureLanguage: Language.italian,
  original: TermText('Puntatore', 'Contiene un indirizzo di memoria.'),
  translations: {
    Language.english: TermText('Pointer', 'Holds a memory address.'),
    Language.chinese: TermText('指针', '保存内存地址。'),
  },
);

void main() {
  /// Starts the app on a phone set to [locale] and opens the glossary of
  /// [course] from the home page.
  Future<void> openGlossary(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    Locale locale = const Locale('zh'),
    String course = 'DIMA',
    List<GlossaryTerm> terms = const [_stateTerm, _isolateTerm, _pointerTerm],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = locale;
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          glossaryTermsProvider.overrideWithValue(terms),
          lecturesProvider.overrideWithBuild(
            (ref, notifier) => [
              for (final c in ['DIMA', 'DIMA', 'C++ / OOP'])
                Lecture(id: c, course: c, title: c, date: DateTime(2026)),
            ],
          ),
        ],
        child: const LectureNotesApp(),
      ),
    );
    await tester.tap(find.byTooltip('Glossary'));
    await tester.pumpAndSettle();
    // each course is listed once, even with several lectures
    await tester.tap(find.text('$course glossary'));
    await tester.pumpAndSettle();
  }

  Future<void> translateTo(WidgetTester tester, Language language) async {
    await tester.tap(find.text(language.label));
    await tester.pumpAndSettle();
  }

  test('Language.fromCode falls back to English', () {
    expect(Language.fromCode('it'), Language.italian);
    expect(Language.fromCode('zh'), Language.chinese);
    expect(Language.fromCode('fr'), Language.english);
  });

  test('fake glossary is translated to Italian and Chinese', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    for (final t in container.read(glossaryTermsProvider)) {
      expect(t.translations.keys, {
        Language.italian,
        Language.chinese,
      }, reason: t.original.term);
    }
  });

  group('GlossaryTerm.matches', () {
    test('ignores case and surrounding spaces', () {
      expect(_stateTerm.matches('  sTaTe ', Language.chinese), isTrue);
    });

    test('searches the original and the chosen translation', () {
      expect(_stateTerm.matches('can change', Language.italian), isTrue);
      expect(_stateTerm.matches('possono', Language.italian), isTrue);
      expect(_stateTerm.matches('状态', Language.chinese), isTrue);
    });

    test('ignores languages that are not shown', () {
      expect(_stateTerm.matches('状态', Language.italian), isFalse);
    });

    test('empty query matches, unrelated text does not', () {
      expect(_stateTerm.matches('', Language.chinese), isTrue);
      expect(_stateTerm.matches('database', Language.chinese), isFalse);
    });
  });

  testWidgets('shows only the terms of the course, in order', (tester) async {
    await openGlossary(tester);

    final cards = tester.widgetList<GlossaryCard>(find.byType(GlossaryCard));
    expect(cards.map((c) => c.term.original.term), ['Isolate', 'State']);
  });

  testWidgets('starts in the language of the phone', (tester) async {
    await openGlossary(tester, locale: const Locale('it'));
    expect(find.text('State'), findsOneWidget);
    expect(find.text('Stato'), findsOneWidget);
    expect(find.text('状态'), findsNothing);
  });

  testWidgets('translation language can be changed', (tester) async {
    await openGlossary(tester);
    expect(find.text('状态'), findsOneWidget);
    expect(find.text('可能变化的数据。'), findsOneWidget);

    await translateTo(tester, Language.italian);
    expect(find.text('Stato'), findsOneWidget);
    expect(find.text('Dati che possono cambiare.'), findsOneWidget);
    expect(find.text('状态'), findsNothing);
    // _isolateTerm has no Italian text
    expect(find.text('No translation yet'), findsOneWidget);

    // the lecture is already in English
    await translateTo(tester, Language.english);
    expect(find.text('State'), findsOneWidget);
    expect(find.text('Stato'), findsNothing);
    expect(find.textContaining('translation'), findsNothing);
  });

  testWidgets('a term that is the same in both languages is shown once', (
    tester,
  ) async {
    const widgetTerm = GlossaryTerm(
      id: 'w',
      course: 'DIMA',
      original: TermText('Widget', 'Building block.'),
      translations: {Language.italian: TermText('Widget', 'Elemento base.')},
    );
    await openGlossary(
      tester,
      locale: const Locale('it'),
      terms: const [widgetTerm],
    );
    expect(find.text('Widget'), findsOneWidget);
    expect(find.text('Elemento base.'), findsOneWidget);
  });

  testWidgets('courses taught in Italian are translated to English', (
    tester,
  ) async {
    // also checks that special characters in the course name work
    await openGlossary(tester, course: 'C++ / OOP', locale: const Locale('en'));
    expect(find.text('C++ / OOP glossary'), findsOneWidget);
    expect(find.text('Puntatore'), findsOneWidget);
    expect(find.text('Pointer'), findsOneWidget);
  });

  testWidgets('search filters the list and can be cleared', (tester) async {
    await openGlossary(tester);

    await tester.enterText(find.byType(TextField), '隔离');
    await tester.pump();
    expect(find.text('Isolate'), findsOneWidget);
    expect(find.text('State'), findsNothing);

    await tester.enterText(find.byType(TextField), 'database');
    await tester.pump();
    expect(find.text('No terms match "database"'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.byType(GlossaryCard), findsNWidgets(2));
  });

  testWidgets('course without terms shows a message', (tester) async {
    await openGlossary(tester, terms: const []);
    expect(find.text('No terms yet'), findsOneWidget);
  });

  testWidgets('phone: one column, back returns home', (tester) async {
    await openGlossary(tester);
    final first = tester.getTopLeft(find.byType(GlossaryCard).first);
    final second = tester.getTopLeft(find.byType(GlossaryCard).last);
    expect(second.dx, first.dx);
    expect(second.dy, greaterThan(first.dy));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('My lectures'), findsOneWidget);
  });

  testWidgets('tablet: two columns', (tester) async {
    await openGlossary(tester, size: const Size(1200, 800));
    final first = tester.getTopLeft(find.byType(GlossaryCard).first);
    final second = tester.getTopLeft(find.byType(GlossaryCard).last);
    expect(second.dy, first.dy);
    expect(second.dx, greaterThan(first.dx));
  });
}

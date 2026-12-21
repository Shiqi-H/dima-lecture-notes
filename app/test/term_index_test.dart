import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/models/term_index.dart';
import 'package:lecture_notes/models/glossary_term.dart';
import 'package:lecture_notes/models/language.dart';

import 'helpers.dart';

const starter = GlossaryTerm(
  id: 'a',
  course: 'DIMA',
  original: TermText('State', 'Values'),
  translations: {
    Language.chinese: TermText('状态', '值'),
    Language.italian: TermText('Stato', 'Valori'),
  },
);
void main() {
  test('a correction keeps the other translation and stays in the course', () {
    const edit = GlossaryTerm(
      id: 'b',
      course: 'DIMA',
      original: TermText('state', 'Updated'),
      translations: {Language.chinese: TermText('状态', '更新')},
    );
    final result = mergeTerms('DIMA', [starter, edit]).single;
    expect(result.original.definition, 'Updated');
    expect(result.translations[Language.italian]!.definition, 'Valori');
    expect(result.translations[Language.chinese]!.definition, '更新');
    expect(mergeTerms('Other', [starter, edit]), isEmpty);
  });
  test('word boundaries keep State out of setState while preserving C++ and Chinese', () {
    expect(termPattern('State').hasMatch('setState'), isFalse);
    expect(termPattern('state').hasMatch('State.'), isTrue);
    expect(termPattern('C++').hasMatch('Try C++!'), isTrue);
    expect(termPattern('组件').hasMatch('一个组件'), isTrue);
  });
  test(
    'local cards cite the matching sentence and include the translation',
    () {
      final cards = dictionaryCards(transcript, [
        starter,
        starter,
      ], Language.chinese);
      expect(cards.single['index'], 1);
      expect(cards.single['answer'], contains('状态'));
      expect(dictionaryCards(transcript, [starter], Language.english), isEmpty);
    },
  );
}

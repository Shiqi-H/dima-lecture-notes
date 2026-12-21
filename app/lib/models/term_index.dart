import 'glossary_term.dart';
import 'language.dart';

import 'transcript.dart';

List<GlossaryTerm> mergeTerms(String course, Iterable<GlossaryTerm> entries) {
  final byName = <String, GlossaryTerm>{};
  for (final t in entries) {
    if (t.course != course) continue;
    final key = t.original.term.toLowerCase();
    final prior = byName[key];
    byName[key] = prior == null
        ? t
        : GlossaryTerm(
            id: t.id,
            course: course,
            original: t.original,
            lectureLanguage: t.lectureLanguage,
            translations: {...prior.translations, ...t.translations},
          );
  }
  final keys = byName.keys.toList()..sort();
  return [for (final key in keys) byName[key]!];
}

RegExp termPattern(String name) {
  final escaped = RegExp.escape(name);
  return RegExp(
    RegExp(r'[\u3400-\u9fff]').hasMatch(name)
        ? escaped
        : '(?<![a-zA-Z0-9_])$escaped(?![a-zA-Z0-9_])',
    caseSensitive: false,
  );
}

/// One source per card. Prefer the longest matching term at each position.
List<Map<String, dynamic>> dictionaryCards(
  Transcript transcript,
  Iterable<GlossaryTerm> terms,
  Language target,
) {
  final entries =
      terms
          .where(
            (t) =>
                t.lectureLanguage.code == transcript.language &&
                t.translations.containsKey(target),
          )
          .toList()
        ..sort(
          (a, b) => b.original.term.length.compareTo(a.original.term.length),
        );
  final patterns = {for (final t in entries) t: termPattern(t.original.term)};
  final result = <Map<String, dynamic>>[];
  final seen = <String>{};
  for (final (i, s) in transcript.sentences.indexed) {
    for (final t in entries) {
      final name = t.original.term;
      if (seen.contains(name.toLowerCase()) || !patterns[t]!.hasMatch(s.text)) {
        continue;
      }
      final translated = t.translations[target]!;
      result.add({
        'index': i,
        'term': name,
        'translation': translated.term,
        'definition': translated.definition,
        'question': 'What does “$name” mean in this lecture?',
        'answer':
            '${t.original.definition}\n${translated.term} · ${translated.definition}',
      });
      seen.add(name.toLowerCase());
      break;
    }
    if (result.length >= 12) break;
  }
  return result;
}

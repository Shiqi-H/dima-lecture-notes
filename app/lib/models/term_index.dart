import 'glossary_term.dart';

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

import 'language.dart';

/// A term and its definition in one language.
class TermText {
  const TermText(this.term, this.definition);

  final String term;
  final String definition;

  bool contains(String lowerCaseQuery) =>
      term.toLowerCase().contains(lowerCaseQuery) ||
      definition.toLowerCase().contains(lowerCaseQuery);
}

/// One entry of a course glossary: the term as used in class plus its
/// translations.
class GlossaryTerm {
  const GlossaryTerm({
    required this.id,
    required this.course,
    this.lectureLanguage = Language.english,
    required this.original,
    this.translations = const {},
  });

  final String id;
  final String course;

  /// The language the lecture is taught in, i.e. the language of [original].
  final Language lectureLanguage;
  final TermText original;
  final Map<Language, TermText> translations;

  /// True if [query] appears in the original text or in its translation to
  /// [language], i.e. in what the user sees.
  bool matches(String query, Language language) {
    final q = query.trim().toLowerCase();
    return original.contains(q) ||
        (translations[language]?.contains(q) ?? false);
  }
}

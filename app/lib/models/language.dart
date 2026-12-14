/// Languages the study material can be shown in.
enum Language {
  english('en', 'English'),
  italian('it', 'Italiano'),
  chinese('zh', '中文');

  const Language(this.code, this.label);

  /// ISO 639-1 code, also meant to be used in the backend API.
  final String code;
  final String label;

  /// The language with this [code], or English if we don't support it.
  static Language fromCode(String code) =>
      values.firstWhere((l) => l.code == code, orElse: () => english);
}

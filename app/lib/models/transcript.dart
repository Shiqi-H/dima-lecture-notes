/// One sentence of a lecture, with its position in the recording.
class Sentence {
  const Sentence({
    required this.start,
    required this.end,
    required this.text,
    this.checks = const [],
  });

  Sentence.fromJson(Map<String, dynamic> json)
    : start = _seconds(json['start']),
      end = _seconds(json['end']),
      checks = (json['checks'] as List? ?? []).whereType<String>().toList(),
      text = json['text'] as String;

  Map<String, dynamic> toJson() => {
    'start': start.inMilliseconds / 1000,
    'end': end.inMilliseconds / 1000,
    'text': text,
    if (checks.isNotEmpty) 'checks': checks,
  };

  final Duration start;
  final Duration end;
  final String text;
  final List<String> checks;

  static Duration _seconds(Object? value) =>
      Duration(milliseconds: ((value! as num) * 1000).round());
}

class Transcript {
  const Transcript({required this.language, required this.sentences});

  Transcript.fromJson(Map<String, dynamic> json)
    : language = json['language'] as String,
      sentences = [
        for (final s in json['sentences'] as List)
          Sentence.fromJson(s as Map<String, dynamic>),
      ];

  Map<String, dynamic> toJson() => {
    'language': language,
    'sentences': [for (final s in sentences) s.toJson()],
  };

  /// ISO 639-1 code of the language spoken in the lecture.
  final String language;
  final List<Sentence> sentences;

  /// Index of the sentence being said at [position], or the last one said if
  /// there is a pause. -1 before the first sentence.
  int indexAt(Duration position) =>
      sentences.lastIndexWhere((s) => s.start <= position);
}

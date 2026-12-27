import 'transcript.dart';
import 'term_index.dart' show termPattern;

typedef Data = Map<String, dynamic>;

class Question {
  const Question(this.index, this.prompt, this.answer);
  final int index;
  final String prompt, answer;
  String get key => 'q$index';

  /// Sample across the whole lecture, using a course term when possible.
  static List<Question> generate(
    Transcript transcript,
    Iterable<String> terms,
  ) {
    final patterns = {
      for (final t in terms)
        if (t.isNotEmpty) t: termPattern(t),
    };
    final candidates = <Question>[];
    final words = RegExp(r'[\p{L}\p{N}]{4,}', unicode: true);
    final stop = {
      'that',
      'this',
      'they',
      'from',
      'with',
      'have',
      'will',
      'about',
      'there',
      'what',
      'these',
      'your',
      'which',
      'when',
      'then',
      'here',
      'also',
      'some',
      'today',
    };
    for (final (i, s) in transcript.sentences.indexed) {
      final choices =
          words
              .allMatches(s.text)
              .map((m) => m[0]!)
              .where((w) => !stop.contains(w.toLowerCase()))
              .toList()
            ..sort((a, b) => b.length.compareTo(a.length));
      final term =
          patterns.keys
              .where((name) => patterns[name]!.hasMatch(s.text))
              .firstOrNull ??
          choices.firstOrNull;
      if (term == null) continue;
      final prompt = s.text.replaceAll(
        patterns[term] ?? termPattern(term),
        '_____',
      );
      candidates.add(Question(i, 'Fill the gap · $prompt', s.text));
    }
    if (candidates.length <= 12) return candidates;
    return [
      for (var i = 0; i < 12; i++)
        candidates[(i * (candidates.length - 1) / 11).round()],
    ];
  }
}

class Review {
  const Review(this.stage, this.due);
  final int stage;
  final DateTime due;
  static const intervals = [1, 3, 7, 14, 30];
  static Review? read(dynamic data) =>
      data is Map && data['stage'] is int && data['due'] is int
      ? Review(
          (data['stage'] as int).clamp(0, 5),
          DateTime.fromMillisecondsSinceEpoch(data['due']),
        )
      : null;
  static Review grade(
    Review? last,
    bool remembered,
    DateTime now,
    DateTime? exam,
  ) {
    final stage = remembered
        ? ((last?.stage ?? 0) + 1).clamp(1, intervals.length)
        : 0;
    var due = now.add(
      remembered
          ? Duration(days: intervals[stage - 1])
          : const Duration(minutes: 10),
    );
    final limit = exam?.subtract(const Duration(days: 1));
    if (limit != null && limit.isAfter(now) && due.isAfter(limit)) due = limit;
    return Review(stage, due);
  }

  Data toJson() => {'stage': stage, 'due': due.millisecondsSinceEpoch};
}

/// Progress is saved by sentence. When [cards] replace the ones in [study],
/// this clears it, except for the questions that stay the same.
Data staleProgress(Data study, List<Data> cards) {
  String key(Map card) => 'model_q${card['index']} ${card['question']}';
  final old = (study['cards'] as List? ?? []).whereType<Map>().map(key).toSet();
  final kept = {
    for (final card in cards)
      if (old.contains(key(card))) 'model_q${card['index']}',
  };
  return {
    for (final k in study.keys)
      if (k.startsWith('model_') && !kept.contains(k)) k: null,
  };
}

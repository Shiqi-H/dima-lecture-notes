import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/models/transcript.dart';
import 'package:lecture_notes/utils/format_duration.dart';

void main() {
  test('indexAt finds the current sentence', () {
    const transcript = Transcript(
      language: 'en',
      sentences: [
        Sentence(
          start: Duration(seconds: 1),
          end: Duration(seconds: 2),
          text: 'a',
        ),
        Sentence(
          start: Duration(seconds: 4),
          end: Duration(seconds: 5),
          text: 'b',
        ),
      ],
    );
    int at(int seconds) => transcript.indexAt(Duration(seconds: seconds));

    expect(at(0), -1);
    expect(at(1), 0);
    expect(at(3), 0, reason: 'pause between sentences');
    expect(at(4), 1);
    expect(at(99), 1);
  });

  test('formatDuration', () {
    expect(formatDuration(Duration.zero), '0:00');
    expect(formatDuration(const Duration(seconds: 75)), '1:15');
    expect(
      formatDuration(const Duration(hours: 1, minutes: 1, seconds: 5)),
      '1:01:05',
    );
  });
}

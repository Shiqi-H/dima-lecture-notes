import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/utils/remind_at.dart';

void main() {
  final now = DateTime(2027, 1, 10, 15);

  test('no exam or exam is over', () {
    expect(remindAt(null, now), DateTime(2027, 1, 11, 15));
    expect(remindAt(DateTime(2027, 1, 5, 9), now), DateTime(2027, 1, 11, 15));
  });

  test('the day before the exam', () {
    expect(remindAt(DateTime(2027, 2, 1, 9), now), DateTime(2027, 1, 31, 9));
  });

  test('the exam is tomorrow', () {
    expect(remindAt(DateTime(2027, 1, 11, 9), now), DateTime(2027, 1, 10, 16));
  });
}

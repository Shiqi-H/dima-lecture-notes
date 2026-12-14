import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/models/language.dart';
import 'package:lecture_notes/models/lecture.dart';
import 'package:lecture_notes/services/user_repository.dart';

import 'helpers.dart';

void main() {
  test('lectures are stored with all their fields', () async {
    final repository = UserRepository(FakeFirebaseFirestore(), 'ada');
    final date = DateTime(2026, 12, 15, 10, 30);
    await repository.saveLecture(
      Lecture(id: 'x', course: 'C++ / OOP', title: 'Puntatori', date: date),
    );
    final saved = (await repository.watchLectures().first).single;
    expect(saved.id, 'x');
    expect(saved.course, 'C++ / OOP');
    expect(saved.title, 'Puntatori');
    expect(saved.date, date);
  });

  test('transcripts survive being stored', () async {
    final repository = UserRepository(FakeFirebaseFirestore(), 'ada');
    expect(await repository.watchTranscript('x').first, isNull);
    await repository.saveLecture(lecture('x'));
    await repository.saveJobId('x', 'job');
    await repository.saveTranscript('x', transcript);
    final saved = (await repository.watchTranscript('x').first)!;
    expect(saved.toJson(), transcript.toJson());
    expect(saved.sentences.last.end, const Duration(milliseconds: 6250));
    expect((await repository.watchLectures().first).single.jobId, isNull);
  });

  test('translation language', () async {
    final repository = UserRepository(FakeFirebaseFirestore(), 'ada');
    expect(await repository.watchTranslationLanguage().first, isNull);
    await repository.saveTranslationLanguage(Language.italian);
    expect(await repository.watchTranslationLanguage().first, Language.italian);
  });

  group('firestore.rules', () {
    UserRepository dataOfAda({required String? signedInAs}) => UserRepository(
      FakeFirebaseFirestore(
        securityRules: File('firestore.rules').readAsStringSync(),
        authObject: Stream.value(
          signedInAs == null ? null : {'uid': signedInAs},
        ),
      ),
      'ada',
    );

    test('users can use their own data', () async {
      final own = dataOfAda(signedInAs: 'ada');
      await own.saveTranslationLanguage(Language.chinese);
      await own.saveLecture(lecture('1'));
      await own.saveTranscript('1', transcript);
      expect(await own.watchLectures().first, hasLength(1));
    });

    for (final other in ['alan', null]) {
      test('${other ?? 'nobody'} cannot', () async {
        final data = dataOfAda(signedInAs: other);
        await expectLater(
          data.saveTranslationLanguage(Language.chinese),
          throwsException,
        );
        await expectLater(data.saveLecture(lecture('1')), throwsException);
        await expectLater(
          data.saveTranscript('1', transcript),
          throwsException,
        );
      });
    }
  });
}

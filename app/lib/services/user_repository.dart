import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study.dart';
import '../models/glossary_term.dart';
import '../models/language.dart';
import '../models/lecture.dart';
import '../models/transcript.dart';

/// Everything we store in Firestore for one user:
///
///     users/{userId}                           settings
///     users/{userId}/lectures/{lectureId}
///     users/{userId}/transcripts/{lectureId}   apart, because they are big
///
/// Writes show up immediately in the streams, also offline, but their futures
/// only complete once the server has confirmed. Don't wait for them in the UI.
class UserRepository {
  UserRepository(this._db, String userId)
    : _user = _db.collection('users').doc(userId);

  final FirebaseFirestore _db;
  final DocumentReference<Map<String, dynamic>> _user;

  CollectionReference<Map<String, dynamic>> get _lectures =>
      _user.collection('lectures');

  CollectionReference<Map<String, dynamic>> get _transcripts =>
      _user.collection('transcripts');

  String newLectureId() => _lectures.doc().id;

  /// Newest first.
  Stream<List<Lecture>> watchLectures() => _lectures
      .orderBy('date', descending: true)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            Lecture(
              id: doc.id,
              course: doc['course'] as String,
              title: doc['title'] as String,
              date: (doc['date'] as Timestamp).toDate(),
              jobId: doc.data()['jobId'] as String?,
            ),
        ],
      );

  Future<void> saveLecture(Lecture lecture) => _lectures.doc(lecture.id).set({
    'course': lecture.course,
    'title': lecture.title,
    'date': Timestamp.fromDate(lecture.date),
  });

  /// Remembers the running transcription of a lecture, null if it is over.
  Future<void> saveJobId(String lectureId, String? jobId) =>
      _lectures.doc(lectureId).update({'jobId': jobId ?? FieldValue.delete()});

  /// Deletes a lecture and its transcript.
  Future<void> deleteLecture(String id) {
    final batch = _db.batch()
      ..delete(_lectures.doc(id))
      ..delete(_transcripts.doc(id))
      ..delete(_user.collection('study').doc(id));
    return batch.commit();
  }

  /// Null if the lecture was not transcribed yet.
  Stream<Transcript?> watchTranscript(String lectureId) =>
      _transcripts.doc(lectureId).snapshots().map((doc) {
        final data = doc.data();
        return data == null ? null : Transcript.fromJson(data);
      });

  /// Also forgets the job that produced it. Saves nothing if the lecture does
  /// not exist.
  Future<void> saveTranscript(String lectureId, Transcript transcript) {
    final batch = _db.batch()
      ..update(_lectures.doc(lectureId), {'jobId': FieldValue.delete()})
      ..set(_transcripts.doc(lectureId), transcript.toJson());
    return batch.commit();
  }

  /// Null if the user never chose one.
  Stream<Language?> watchTranslationLanguage() => _user.snapshots().map((doc) {
    final code = doc.data()?['translationLanguage'] as String?;
    return code == null ? null : Language.fromCode(code);
  });

  Future<void> saveTranslationLanguage(Language language) => _user.set({
    'translationLanguage': language.code,
  }, SetOptions(merge: true));

  Stream<Data> watchStudy(String id) =>
      _user.collection('study').doc(id).snapshots().map((d) => d.data() ?? {});

  Future<void> saveStudy(String id, Data patch) =>
      _user.collection('study').doc(id).set(patch, SetOptions(merge: true));

  Stream<List<GlossaryTerm>> watchTerms() => _user
      .collection('terms')
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            GlossaryTerm(
              id: doc.id,
              course: doc['course'],
              original: TermText(doc['term'], doc['definition']),
              lectureLanguage: Language.fromCode(doc['source']),
              translations: {
                for (final lang in Language.values)
                  if (doc.data()[lang.code] case {
                    'term': String name,
                    'definition': String meaning,
                  })
                    lang: TermText(name, meaning),
              },
            ),
        ],
      );

  Future<void> saveTerm(
    String course,
    TermText original,
    Language source,
    Language target,
    TermText translation,
  ) {
    final id = base64Url.encode(
      utf8.encode(jsonEncode([course, original.term.toLowerCase()])),
    );
    return _user.collection('terms').doc(id).set({
      'course': course,
      'term': original.term,
      'definition': original.definition,
      'source': source.code,
      if (target != source && translation.term.isNotEmpty)
        target.code: {
          'term': translation.term,
          'definition': translation.definition,
        },
    }, SetOptions(merge: true));
  }
}

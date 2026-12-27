import 'dart:async';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/app.dart';
import 'package:lecture_notes/models/ai_settings.dart';
import 'package:lecture_notes/models/language.dart';
import 'package:lecture_notes/models/lecture.dart';
import 'package:lecture_notes/models/outline.dart';
import 'package:lecture_notes/models/study.dart';
import 'package:lecture_notes/models/transcript.dart';
import 'package:lecture_notes/models/transcription_job.dart';
import 'package:lecture_notes/providers/ai_providers.dart';
import 'package:lecture_notes/providers/lecture_providers.dart';
import 'package:lecture_notes/providers/player_providers.dart';
import 'package:lecture_notes/providers/transcription_providers.dart';
import 'package:lecture_notes/providers/user_providers.dart';
import 'package:lecture_notes/services/ai_settings_store.dart';
import 'package:lecture_notes/services/auth_service.dart';
import 'package:lecture_notes/services/lecture_player.dart';
import 'package:lecture_notes/services/processing_api.dart';
import 'package:lecture_notes/services/recording_storage.dart';
import 'package:lecture_notes/services/user_repository.dart';
import 'package:material_ui/material_ui.dart';

const phone = Size(400, 800);
const tablet = Size(1200, 800);

const transcript = Transcript(
  language: 'en',
  sentences: [
    Sentence(
      start: Duration.zero,
      end: Duration(seconds: 2),
      text: 'Good morning.',
    ),
    Sentence(
      start: Duration(seconds: 3),
      end: Duration(milliseconds: 6250),
      text: 'Today we talk about state.',
    ),
  ],
);

Lecture lecture(String id, {String course = 'DIMA', int day = 1}) => Lecture(
  id: id,
  course: course,
  title: 'Lecture $id',
  date: DateTime(2026, 10, day),
);

/// Accounts are the entries of [passwords]; the email is also the user id.
class FakeAuth implements AuthService {
  FakeAuth({this.userId});

  final passwords = {'ada@polimi.it': 'correct horse'};
  final resets = <String>[];
  final _changes = StreamController<String?>.broadcast();

  @override
  String? userId;

  @override
  Stream<String?> get userIdChanges => _changes.stream;

  void _set(String? id) {
    userId = id;
    _changes.add(id);
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (passwords[email] != password) {
      throw const AuthException('Wrong email or password');
    }
    _set(email);
  }

  @override
  Future<void> register(String email, String password) async {
    if (passwords.containsKey(email)) {
      throw const AuthException('There is already an account with this email');
    }
    passwords[email] = password;
    _set(email);
  }

  @override
  Future<void> sendPasswordReset(String email) async => resets.add(email);

  @override
  Future<void> signOut() async => _set(null);
}

class FakeStorage implements RecordingStorage {
  PickedRecording? picked = PickedRecording(
    fileName: 'Lecture 3.final.m4a',
    read: () => const Stream.empty(),
  );
  bool saveFails = false;
  int cleared = 0;

  /// Ids of the lectures with a recording on this device.
  final saved = <String>{};

  @override
  Future<PickedRecording?> pick() async => picked;

  @override
  Future<void> clearPicked() async => cleared++;

  @override
  Future<String?> find(String lectureId) async =>
      saved.contains(lectureId) ? '/recordings/$lectureId' : null;

  @override
  Future<void> save(String lectureId, PickedRecording recording) async {
    if (saveFails) throw const FileSystemException('disk full');
    saved.add(lectureId);
  }

  @override
  Future<void> delete(String lectureId) async => saved.remove(lectureId);
}

const fakeOutline = Outline('Widgets', [
  OutlineSection(0, 'What state is', [OutlinePoint(1, 'State changes on tap')]),
]);
const fakeTerm = {
  'index': 1,
  'term': 'talk',
  'translation': 'stato',
  'definition': 'dati',
};

class FakeAiStore extends AiSettingsStore {
  final saved = <String, AiSettings>{};

  @override
  Future<AiSettings> load(String userId) async =>
      saved[userId] ?? const AiSettings();

  @override
  Future<void> save(String userId, AiSettings settings) async =>
      saved[userId] = settings;
}

/// Answers with [replies] one after the other, repeating the last one.
/// A null reply means that the server cannot be reached.
class FakeApi extends ProcessingApi {
  FakeApi(this.replies);

  List<TranscriptionJob?> replies;
  int uploads = 0;

  /// The glossary terms sent with the last upload.
  List<String> terms = const [];

  /// True if the server was restarted and lost its jobs.
  bool forgotten = false;

  Exception? modelsError;

  final outlines = <AiSettings>[];
  List<String> hints = [];

  Completer<void>? outlineAnswer;

  @override
  Future<List<String>> models(AiProvider provider, String key) async =>
      modelsError == null ? ['model-a', 'model-b'] : throw modelsError!;

  @override
  Future<(Outline, List<Data>)> outline(
    Transcript transcript,
    Language language,
    AiSettings settings,
    List<String> terms,
  ) async {
    outlines.add(settings);
    hints = terms;
    await outlineAnswer?.future;
    return (fakeOutline, [fakeTerm]);
  }

  @override
  Future<String> createJob(
    String audioPath, {
    List<String> terms = const [],
  }) async {
    uploads++;
    this.terms = terms;
    return 'job';
  }

  @override
  Future<TranscriptionJob?> getJob(String id) async {
    if (forgotten) return null;
    final reply = replies.length > 1 ? replies.removeAt(0) : replies.single;
    return reply ?? (throw const SocketException('unreachable'));
  }
}

const doneJob = TranscriptionJob(
  id: 'job',
  status: JobStatus.done,
  transcript: transcript,
);

class FakePlayer implements LecturePlayer {
  final _positions = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  Duration? soughtTo;
  bool disposed = false;

  @override
  Future<Duration> load(String path) async => const Duration(seconds: 10);
  @override
  Stream<Duration> get position => _positions.stream;
  @override
  Stream<bool> get playing => _playing.stream;
  @override
  void play() => _playing.add(true);
  @override
  void pause() => _playing.add(false);
  @override
  void seek(Duration position) {
    soughtTo = position;
    _positions.add(position);
  }

  @override
  void dispose() => disposed = true;
}

/// The app with everything outside of it replaced by fakes. Firestore is an
/// in-memory version, used through the real [UserRepository].
class TestApp {
  TestApp({String? userId = 'ada@polimi.it'}) : auth = FakeAuth(userId: userId);

  final FakeAuth auth;
  final storage = FakeStorage();
  final aiStore = FakeAiStore();
  final db = FakeFirebaseFirestore();
  final players = <FakePlayer>[];
  var api = FakeApi([doneJob]);

  UserRepository get repository => UserRepository(db, 'ada@polimi.it');

  Future<bool> hasTranscript(WidgetTester tester, String lectureId) async {
    final saved = await tester.runAsync(
      () => repository.watchTranscript(lectureId).first,
    );
    return saved != null;
  }

  /// Starts the app, or starts it again with the same data.
  Future<void> start(
    WidgetTester tester, {
    Size size = phone,
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(db),
          recordingStorageProvider.overrideWithValue(storage),
          processingApiProvider.overrideWithValue(api),
          aiSettingsStoreProvider.overrideWithValue(aiStore),
          playerFactoryProvider.overrideWithValue(() {
            players.add(FakePlayer());
            return players.last;
          }),
          ...overrides,
        ],
        child: const LectureNotesApp(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

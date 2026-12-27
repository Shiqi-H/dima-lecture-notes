import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:lecture_notes/app.dart';
import 'package:lecture_notes/firebase_options.dart';
import 'package:lecture_notes/models/ai_settings.dart';
import 'package:lecture_notes/models/outline.dart';
import 'package:lecture_notes/providers/lecture_providers.dart';
import 'package:lecture_notes/providers/study_providers.dart';
import 'package:lecture_notes/services/ai_settings_store.dart';
import 'package:lecture_notes/services/recording_storage.dart';
import 'package:lecture_notes/services/slides.dart';
import 'package:lecture_notes/services/user_repository.dart';
import 'package:lecture_notes/services/reminders.dart';
import 'package:lecture_notes/widgets/outline_view.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';

// Recordings can also be videos: --dart-define=RECORDING=mp4
const recordingType = String.fromEnvironment('RECORDING', defaultValue: 'wav');
// 本地 Ollama 的模型名，不填就跳过大纲 (outline)
const outlineModel = String.fromEnvironment('OUTLINE_MODEL');
// Change it if another program uses the port of the emulator
const firestorePort = int.fromEnvironment('FIRESTORE_PORT', defaultValue: 8080);

Future<List<int>> fixture(String ext) async {
  final r = await http.get(Uri.parse('http://127.0.0.1:18746/widgets.$ext'));
  if (r.statusCode != 200) throw HttpException('Missing local fixture $ext');
  return r.bodyBytes;
}

class FixtureStorage extends RecordingStorage {
  @override
  Future<PickedRecording> pick() async {
    final bytes = await fixture(recordingType);
    return PickedRecording(
      fileName: 'Widgets.$recordingType',
      read: () => Stream.value(bytes),
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Lecture lifecycle with local Firebase, native plugins and Whisper',
    (t) async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final auth = FirebaseAuth.instance;
      // Android reaches the computer through `adb reverse`, not 10.0.2.2
      await auth.useAuthEmulator(
        '127.0.0.1',
        9099,
        automaticHostMapping: false,
      );
      final db = FirebaseFirestore.instance;
      db.useFirestoreEmulator(
        '127.0.0.1',
        firestorePort,
        automaticHostMapping: false,
      );
      await auth.signOut();
      final storage = FixtureStorage();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            recordingStorageProvider.overrideWithValue(storage),
            slidePickerProvider.overrideWithValue((id) async {
              final tmp = File('${(await Slides.file(id)).path}.part');
              await tmp.writeAsBytes(await fixture('pdf'));
              return (file: tmp, name: 'widgets.pdf');
            }),
          ],
          child: const LectureNotesApp(),
        ),
      );
      final tablet = t.view.physicalSize.width / t.view.devicePixelRatio >= 600;
      Future<void> wait(Finder f, {int seconds = 12}) async {
        final until = DateTime.now().add(Duration(seconds: seconds));
        while (f.evaluate().isEmpty && DateTime.now().isBefore(until)) {
          await t.pump(const Duration(milliseconds: 200));
        }
        expect(
          f,
          findsWidgets,
          reason:
              'Missing $f. Visible text: ${t.widgetList<Text>(find.byType(Text)).map((w) => w.data).take(18)}',
        );
      }

      Future<void> tap(Finder f) async {
        await wait(f);
        await t.ensureVisible(f.first);
        await t.pump(const Duration(milliseconds: 250));

        await t.tap(f.first);
        await t.pump(const Duration(milliseconds: 600));
      }

      Future<void> press(String s) => tap(find.text(s));
      Future<void> icon(String s) => tap(find.byTooltip(s));
      Future<void> enter(int i, String s) async {
        await t.enterText(find.byType(TextFormField).at(i), s);
        await t.pump(const Duration(milliseconds: 200));
      }

      Future<void> back() async {
        await t.pageBack();
        await t.pump(const Duration(milliseconds: 600));
      }

      final email = 'test${DateTime.now().microsecondsSinceEpoch}@example.test';
      final password = 'test-${DateTime.now().microsecondsSinceEpoch}';
      await press('Sign in');
      await wait(find.text('Enter your email address'));
      await press('Create a new account');
      await enter(0, email);
      await enter(1, password);
      await press('Create account');
      await wait(find.text('My lectures'));
      final repo = UserRepository(db, auth.currentUser!.uid);
      debugPrint('PASS registration and validation');
      await icon('Sign out');
      await wait(find.text('Sign in'));
      await enter(0, email);
      await enter(1, password);
      await press('Forgot your password?');
      await wait(find.textContaining('we sent it an email'));
      await press('Sign in');
      await wait(find.text('My lectures'));
      await icon('Settings');
      await press('中文');
      await back();
      await icon('Import recording');
      await wait(find.text('Import'));
      await enter(1, 'DIMA');
      await press('Import');
      await wait(find.text('Transcript'), seconds: 150);
      expect(find.text('My lectures'), tablet ? findsOneWidget : findsNothing);
      final lecture = (await repo.watchLectures().first).single;
      final id = lecture.id;
      final transcript = (await repo
          .watchTranscript(id)
          .firstWhere((v) => v != null))!;
      expect(transcript.sentences.length, greaterThanOrEqualTo(3));
      // everything else also passes with the local cache alone
      await db.waitForPendingWrites().timeout(const Duration(seconds: 20));
      final remote = await db
          .doc('users/${auth.currentUser!.uid}/transcripts/$id')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
      expect(remote.exists, isTrue);
      debugPrint('PASS transcript read back from the server');
      debugPrint(
        'PASS reset, login, import, transcription and layout tablet=$tablet',
      );
      await wait(find.byTooltip('Play'));
      await press(transcript.sentences[1].text);
      await wait(find.byTooltip('Pause'));
      await icon('Pause');
      await wait(find.byType(Slider));
      expect(t.widget<Slider>(find.byType(Slider)).value, greaterThan(1000));
      await icon('Sentence actions');
      await press('Correct sentence');
      final edited = '${transcript.sentences.first.text} Verified.';
      await enter(0, edited);
      await press('Save');
      await wait(find.text(edited));
      debugPrint('PASS native audio seek, pause and correction');
      await icon('Sentence actions');
      await press('Add term');
      await enter(0, 'Test concept');
      await enter(2, '测试术语');
      await enter(3, '定义');
      await press('Save');
      await press('Notes');
      await press('Align PDF slides');
      await wait(find.text('widgets.pdf'), seconds: 35);
      await wait(find.textContaining('p1 ·'));
      await icon('Preview page');
      await wait(find.byType(PdfViewPinch));
      await t.pump(const Duration(seconds: 1));
      await back();
      await tap(find.textContaining('p1 ·'));
      await wait(find.text(edited));
      await icon('Pause');
      debugPrint('PASS PDF upload, alignment, viewer and linked section');
      // 真的 Keychain / Keystore，单元测试测不到
      final store = AiSettingsStore();
      await store.save('test', const AiSettings().withKey('secret'));
      expect((await store.load('test')).key, 'secret');
      debugPrint('PASS key storage');
      await press('Outline');
      if (outlineModel.isNotEmpty) {
        await press('Write the outline');
        await wait(find.text('AI model for the outlines'));
        await press('Connect');
        await press('Model');
        await tap(find.text(outlineModel).last);
        await back();
        await press('Write the outline');
        await wait(find.text('Mind map'), seconds: 150);
        final study = await repo.watchStudy(id).first;
        final outline = Outline.fromJson(study['outline']);
        await press('Mind map');
        await press(outline.sections.first.title);
        await press(outline.sections.first.points.first.text);
        await icon('Pause');
        debugPrint('PASS outline, mind map and playback from a point');
      }
      // 大纲很长的时候要先往下滚 (scroll)，不然这一行还没创建
      await t.scrollUntilVisible(
        find.text('Set exam date'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(OutlineView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await press('Set exam date');
      await wait(find.byType(DatePickerDialog));
      await press('OK');
      await wait(find.textContaining('Exam ·'));
      await Reminders.init();
      final plugin = FlutterLocalNotificationsPlugin();
      final allowed = Platform.isIOS
          ? await plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()!
                .requestPermissions(provisional: true)
          // granted before the test, see docs/android-testing.md
          : await plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()!
                .areNotificationsEnabled();
      expect(allowed, isTrue);
      await Reminders.schedule(
        id,
        DateTime.now().add(const Duration(hours: 1)),
      );
      await t.pump(const Duration(milliseconds: 500));
      expect(await plugin.pendingNotificationRequests(), isNotEmpty);
      await icon('Cancel reminder');
      await t.pump(const Duration(seconds: 1));
      expect(await plugin.pendingNotificationRequests(), isEmpty);
      debugPrint('PASS native notification queue');
      debugPrint('PASS exam date');
      if (!tablet) await back();
      await icon('Courses');
      await tap(find.widgetWithText(PopupMenuItem<String>, 'DIMA'));
      await icon('Glossary');
      await press('DIMA glossary');
      await wait(find.byType(TextField));
      await t.enterText(find.byType(TextField), '测试术语');
      await t.pump(const Duration(milliseconds: 350));
      await wait(find.text('Test concept'));
      await icon('Clear search');
      await press('Italiano');
      await t.pump(const Duration(milliseconds: 500));
      await back();
      await icon('Delete');
      await press('Cancel');
      await icon('Delete');
      await press('Delete');
      await wait(find.textContaining('No lectures yet'));
      expect(await storage.find(id), isNull);
      expect(await (await Slides.file(id)).exists(), isFalse);
      expect(await repo.watchTranscript(id).first, isNull);
      expect(await repo.watchStudy(id).first, isEmpty);
      await icon('Sign out');
      await wait(find.text('Sign in'));
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      debugPrint('PASS glossary, course filter, delete and sign out');
    },
    // Let the system manage accessibility during this pointer-driven workflow.
    semanticsEnabled: false,
    timeout: const Timeout(Duration(minutes: 6)),
  );
}

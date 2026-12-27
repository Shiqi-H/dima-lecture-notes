import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lecture_notes/models/ai_settings.dart';
import 'package:lecture_notes/models/language.dart';
import 'package:lecture_notes/models/outline.dart';
import 'package:lecture_notes/models/study.dart';
import 'package:lecture_notes/providers/user_providers.dart';
import 'package:lecture_notes/services/processing_api.dart';
import 'package:lecture_notes/services/user_repository.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

// 模拟没网 (offline)：能存本地，但是等不到服务器确认
class OfflineRepository extends UserRepository {
  OfflineRepository(super.db, super.userId);

  @override
  Future<void> saveStudy(String id, Data patch) {
    super.saveStudy(id, patch).ignore();
    return Completer<void>().future;
  }
}

const deepseek = AiSettings(
  provider: AiProvider.deepseek,
  keys: {'deepseek': 'secret'},
  models: {'deepseek': 'chat'},
);
const local = AiSettings(models: {'ollama': 'qwen'});

void main() {
  Future<TestApp> open(
    WidgetTester t, {
    AiSettings settings = local,
    Size size = phone,
    bool offline = false,
  }) async {
    final app = TestApp();
    app.aiStore.saved['ada@polimi.it'] = settings;
    app.storage.saved.add('x');
    await app.repository.saveLecture(lecture('x'));
    await app.repository.saveTranscript('x', transcript);
    await app.start(
      t,
      size: size,
      overrides: [
        if (offline)
          userRepositoryProvider.overrideWithValue(
            OfflineRepository(app.db, 'ada@polimi.it'),
          ),
      ],
    );
    await t.tap(find.text('Lecture x'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Outline'));
    await t.pumpAndSettle();
    await t.tap(find.text('Outline'));
    await t.pumpAndSettle();
    return app;
  }

  Future<void> write(WidgetTester t) async {
    await t.ensureVisible(find.text('Write the outline'));
    await t.tap(find.text('Write the outline'));
    await t.pumpAndSettle();
  }

  testWidgets('an outline is written, saved, and plays the recording', (
    t,
  ) async {
    final app = await open(t);
    await write(t);
    expect(find.text('1. What state is'), findsOneWidget);
    await t.tap(find.text('State changes on tap'));
    await t.pumpAndSettle();
    expect(app.players.last.soughtTo, const Duration(seconds: 3));

    expect(app.api.hints, contains(startsWith('Breakpoint: The screen width')));

    final saved = await t.runAsync(() => app.repository.watchStudy('x').first);
    expect(Outline.fromJson(saved!['outline']).title, 'Widgets');
    final terms = await t.runAsync(() => app.repository.watchTerms().first);
    expect(terms!.single.original.term, 'talk');
    expect(terms.single.original.definition, 'Today we talk about state.');
  });

  testWidgets('it is shown without internet', (t) async {
    await open(t, offline: true);
    await write(t);
    expect(find.text('1. What state is'), findsOneWidget);
  });

  testWidgets('it goes on when the user leaves the page', (t) async {
    final app = await open(t);
    final answer = app.api.outlineAnswer = Completer();
    await t.tap(find.text('Write the outline'));
    await t.pump();
    expect(find.text('Writing the outline…'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    answer.complete();
    await t.pumpAndSettle();
    final saved = await t.runAsync(() => app.repository.watchStudy('x').first);
    expect(saved!['outline'], isNotNull);
  });

  testWidgets('nothing goes to a cloud provider without a confirmation', (
    t,
  ) async {
    final app = await open(t, settings: deepseek);
    await write(t);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(app.api.outlines, isEmpty);
    await write(t);
    await t.tap(find.text('Send'));
    await t.pumpAndSettle();
    expect(app.api.outlines.single.key, 'secret');
    expect(find.text('1. What state is'), findsOneWidget);
  });

  testWidgets('the reason of a failure is shown', (t) async {
    final app = await open(t);
    app.api.outlineAnswer = Completer()
      ..future.ignore()
      ..completeError(const ServiceException('No credit left'));
    await write(t);
    expect(find.text('No credit left'), findsOneWidget);
    expect(find.text('Write the outline'), findsOneWidget);
  });

  testWidgets('without a model it opens the settings', (t) async {
    await open(t, settings: const AiSettings());
    await write(t);
    expect(find.text('AI model for the outlines'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Write the outline'), findsOneWidget);
  });

  testWidgets('the mind map opens one section at a time and plays a point', (
    t,
  ) async {
    final app = await open(t);
    await app.repository.saveStudy('x', {
      'outline': const Outline('Widgets', [
        OutlineSection(0, 'First', [OutlinePoint(0, 'Point A')]),
        OutlineSection(1, 'Second', [
          OutlinePoint(1, 'Point B'),
          OutlinePoint(1, 'Point C'),
        ]),
      ]).toJson(),
    });
    await t.pumpAndSettle();
    await t.tap(find.text('Mind map'));
    await t.pumpAndSettle();
    expect(find.text('Point A'), findsNothing);
    await t.tap(find.text('First'));
    await t.pumpAndSettle();
    expect(find.text('Point A'), findsOneWidget);
    await t.tap(find.text('Second'));
    await t.pumpAndSettle();
    expect(find.text('Point A'), findsNothing);
    await t.tap(find.text('Point C'));
    await t.pumpAndSettle();
    expect(find.text('Mind map'), findsOneWidget);
    expect(app.players.last.soughtTo, const Duration(seconds: 3));
  });

  testWidgets('small phone with 200 percent text', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await open(t, size: const Size(375, 667));
    await write(t);
    await t.scrollUntilVisible(
      find.text('Mind map'),
      -100,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .last,
    );
    await t.tap(find.text('Mind map'));
    await t.pumpAndSettle();
    await t.tap(find.text('What state is'));
    await t.pumpAndSettle();
    expect(find.text('State changes on tap'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('service', () {
    ProcessingApi api(Object body, int status, [List<http.Request>? sent]) =>
        ProcessingApi(
          baseUrl: 'http://test',
          client: MockClient((request) async {
            sent?.add(request);
            return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
          }),
        );

    test('the key travels in a header, not in the address or body', () async {
      final sent = <http.Request>[];
      final (outline, terms) = await api(
        {
          ...fakeOutline.toJson(),
          'terms': [fakeTerm],
        },
        200,
        sent,
      ).outline(transcript, Language.chinese, deepseek, ['State: data']);
      expect(outline.sections, hasLength(1));
      expect(terms, hasLength(1));
      expect(sent.single.headers['X-Provider-Key'], 'secret');
      expect(sent.single.body, isNot(contains('secret')));
      final body = jsonDecode(sent.single.body);
      expect(body, containsPair('language', 'zh'));
      expect(body['terms'], ['State: data']);
      expect('${sent.single.url}', 'http://test/outline');
    });

    test('explained errors and unexpected ones', () async {
      await expectLater(
        api({'detail': 'Wrong key'}, 401).models(AiProvider.openai, 'k'),
        throwsA(
          isA<ServiceException>().having((e) => e.message, 'm', 'Wrong key'),
        ),
      );
      await expectLater(
        api({}, 500).models(AiProvider.openai, 'k'),
        throwsException,
      );
      expect(await api(['a'], 200).models(AiProvider.openai, 'k'), ['a']);
    });
  });
}

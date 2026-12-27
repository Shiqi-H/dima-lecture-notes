import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/models/ai_settings.dart';
import 'package:lecture_notes/services/ai_settings_store.dart';
import 'package:lecture_notes/services/processing_api.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  const user = 'ada@polimi.it';

  Future<TestApp> open(WidgetTester t) async {
    final app = TestApp();
    await app.start(t);
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    return app;
  }

  Future<void> choose(WidgetTester t, String from, String to) async {
    await t.tap(find.text(from).last);
    await t.pumpAndSettle();
    await t.tap(find.text(to).last);
    await t.pumpAndSettle();
  }

  testWidgets('connect to a provider, choose a model, remove the key', (
    t,
  ) async {
    final app = await open(t);
    await choose(t, 'Ollama (our server)', 'DeepSeek');
    await t.enterText(find.byType(TextField), ' secret ');
    await t.tap(find.text('Connect'));
    await t.pumpAndSettle();
    await choose(t, 'Model', 'model-b');
    expect(app.aiStore.saved[user]!.toJson(), {
      'provider': 'deepseek',
      'keys': {'deepseek': 'secret'},
      'models': {'deepseek': 'model-b'},
    });

    await choose(t, 'DeepSeek', 'Kimi');
    expect(find.text('Remove key'), findsNothing);
    await choose(t, 'Kimi', 'DeepSeek');
    expect(find.text('Model: model-b'), findsOneWidget);

    await t.tap(find.text('Remove key'));
    await t.pumpAndSettle();
    expect(app.aiStore.saved[user]!.key, isEmpty);
    expect(app.aiStore.saved[user]!.model, isNull);
  });

  testWidgets('a wrong key is explained and not saved', (t) async {
    final app = await open(t);
    app.api.modelsError = const ServiceException('Wrong key');
    await choose(t, 'Ollama (our server)', 'OpenAI (GPT)');
    await t.enterText(find.byType(TextField), 'bad');
    await t.tap(find.text('Connect'));
    await t.pumpAndSettle();
    expect(find.text('Wrong key'), findsOneWidget);
    expect(app.aiStore.saved[user]!.key, isEmpty);
  });

  testWidgets('the language of the outlines is saved', (t) async {
    final app = await open(t);
    await t.tap(find.text('中文'));
    await t.pumpAndSettle();
    final saved = await t.runAsync(
      () => app.repository.watchTranslationLanguage().first,
    );
    expect(saved!.code, 'zh');
  });

  test('keys are kept apart for every account of the device', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = AiSettingsStore();
    await store.save('ada', const AiSettings().withKey('k').withModel('m'));
    expect((await store.load('ada')).model, 'm');
    expect((await store.load('ada')).key, 'k');
    expect((await store.load('bob')).key, isEmpty);
  });
}

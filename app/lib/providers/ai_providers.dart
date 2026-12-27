import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ai_settings.dart';
import '../models/glossary_term.dart';
import '../models/language.dart';
import '../models/transcript.dart';
import '../services/ai_settings_store.dart';
import '../services/processing_api.dart';
import 'glossary_providers.dart';
import 'transcription_providers.dart';
import 'user_providers.dart';

final aiSettingsStoreProvider = Provider((ref) => AiSettingsStore());

class AiSettingsNotifier extends AsyncNotifier<AiSettings> {
  @override
  Future<AiSettings> build() async {
    final userId = ref.watch(userIdProvider);
    if (userId == null) return const AiSettings();
    return ref.watch(aiSettingsStoreProvider).load(userId);
  }

  Future<void> save(AiSettings settings) async {
    final userId = ref.read(userIdProvider)!;
    await ref.read(aiSettingsStoreProvider).save(userId, settings);
    state = AsyncData(settings);
  }
}

final aiSettingsProvider =
    AsyncNotifierProvider<AiSettingsNotifier, AiSettings>(
      AiSettingsNotifier.new,
    );

// 生成要几分钟，状态放在 provider 里，退出页面也不会丢
class OutlineNotifier extends Notifier<AsyncValue<void>> {
  OutlineNotifier(this.id);
  final String id;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> generate(Transcript transcript, String course) async {
    if (state.isLoading) return;
    state = const AsyncLoading();

    final repo = ref.read(userRepositoryProvider)!;
    final api = ref.read(processingApiProvider);
    final lang = ref.read(translationLanguageProvider);
    try {
      final settings = await ref.read(aiSettingsProvider.future);
      final glossary = ref.read(courseGlossaryProvider(course));
      final hints = <String>[];
      for (final t in glossary) {
        hints.add('${t.original.term}: ${t.original.definition}');
      }
      final (outline, terms) = await api.outline(
        transcript,
        lang,
        settings,
        hints,
      );

      // 这里不能 await，没网的时候会一直等
      repo.saveStudy(id, {'outline': outline.toJson()}).ignore();

      final known = <String>{};
      for (final t in ref.read(courseGlossaryProvider(course))) {
        known.add(t.original.term.toLowerCase());
      }
      for (final t in terms) {
        final String term = t['term'];
        if (known.contains(term.toLowerCase())) continue;
        known.add(term.toLowerCase());
        final quote = transcript.sentences[t['index']].text;
        repo
            .saveTerm(
              course,
              TermText(term, quote),
              Language.fromCode(transcript.language),
              lang,
              TermText(t['translation'], t['definition']),
            )
            .ignore();
      }
      state = const AsyncData(null);
    } on ServiceException catch (e, stack) {
      state = AsyncError(e.message, stack);
    } on Exception catch (_, stack) {
      state = AsyncError('Could not write the outline', stack);
    }
  }
}

final outlineProvider =
    NotifierProvider.family<OutlineNotifier, AsyncValue<void>, String>(
      OutlineNotifier.new,
    );

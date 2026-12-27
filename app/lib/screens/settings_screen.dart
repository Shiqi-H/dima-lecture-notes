import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/ai_settings.dart';
import '../models/language.dart';
import '../providers/ai_providers.dart';
import '../providers/glossary_providers.dart';
import '../providers/transcription_providers.dart';
import '../providers/user_providers.dart';
import '../services/processing_api.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final selected = ref.watch(translationLanguageProvider);
    final settings = ref.watch(aiSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Language of outlines and translations',
              style: theme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final l in Language.values)
                  ChoiceChip(
                    label: Text(l.label),
                    selected: l == selected,
                    onSelected: (_) => ref
                        .read(userRepositoryProvider)
                        ?.saveTranslationLanguage(l)
                        .ignore(),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('AI model for the outlines', style: theme.titleMedium),
            const SizedBox(height: 8),
            switch (settings) {
              AsyncValue(:final value?) => _AiForm(
                key: ValueKey(value.provider),
                settings: value,
              ),
              _ => const LinearProgressIndicator(),
            },
          ],
        ),
      ),
    );
  }
}

// 点 Connect 会去拿模型列表 (models)，能拿到就说明 key 是对的
class _AiForm extends ConsumerStatefulWidget {
  const _AiForm({super.key, required this.settings});
  final AiSettings settings;

  @override
  ConsumerState<_AiForm> createState() => _AiFormState();
}

class _AiFormState extends ConsumerState<_AiForm> {
  late final _key = TextEditingController(text: widget.settings.key);
  List<String> _models = [];
  bool _busy = false;
  String? _error;

  AiSettings get _settings => widget.settings;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save(AiSettings s) =>
      ref.read(aiSettingsProvider.notifier).save(s);

  Future<void> _connect() async {
    final key = _key.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final models = await ref
          .read(processingApiProvider)
          .models(_settings.provider, key);
      if (!mounted) return;
      _models = models;
      if (models.isEmpty) _error = 'This provider has no models to use';
      await _save(_settings.withKey(key));
    } on ServiceException catch (e) {
      _error = e.message;
    } on Exception {
      _error = 'Could not reach our server';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = _settings.provider;
    final model = _settings.model;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<AiProvider>(
          initialValue: provider,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Provider'),
          items: [
            for (final p in AiProvider.values)
              DropdownMenuItem(value: p, child: Text(p.label)),
          ],
          onChanged: _busy ? null : (p) => _save(_settings.use(p!)),
        ),
        const SizedBox(height: 12),
        if (provider.isCloud) ...[
          TextField(
            controller: _key,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'API key'),
          ),
          const SizedBox(height: 8),
          Text(
            'Saved only on this device. It passes through our server, which '
            'does not keep it: use a network you trust. ${provider.label} will '
            'receive the transcripts, and may charge your account.',
          ),
        ] else
          const Text('Transcripts do not leave our server.'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : _connect,
          child: Text(_busy ? 'Connecting…' : 'Connect'),
        ),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 16),
        if (_models.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: _models.contains(model) ? model : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Model'),
            items: [
              for (final m in _models)
                DropdownMenuItem(value: m, child: Text(m)),
            ],
            onChanged: (m) => _save(_settings.withModel(m!)),
          )
        else if (model != null)
          Text('Model: $model'),
        if (_settings.key.isNotEmpty)
          TextButton(
            onPressed: _busy
                ? null
                : () {
                    _key.clear();
                    setState(() => _models = []);
                    _save(_settings.disconnect());
                  },
            child: const Text('Remove key'),
          ),
      ],
    );
  }
}

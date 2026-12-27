import 'study.dart';

// id 要和后端 (backend) 里的名字一样
enum AiProvider {
  ollama('ollama', 'Ollama (our server)'),
  openai('openai', 'OpenAI (GPT)'),
  deepseek('deepseek', 'DeepSeek'),
  kimi('kimi', 'Kimi'),
  kimiChina('kimi-cn', 'Kimi (China)'),
  qwen('qwen', 'Qwen'),
  qwenChina('qwen-cn', 'Qwen (China)'),
  gemini('gemini', 'Google Gemini');

  const AiProvider(this.id, this.label);
  final String id, label;

  bool get isCloud => this != ollama;
}

// 每个厂商 (provider) 的 key 和模型分开存
class AiSettings {
  const AiSettings({
    this.provider = AiProvider.ollama,
    this.keys = const {},
    this.models = const {},
  });

  final AiProvider provider;
  final Map<String, String> keys, models;

  String get key => keys[provider.id] ?? '';
  String? get model => models[provider.id];

  AiSettings use(AiProvider provider) =>
      AiSettings(provider: provider, keys: keys, models: models);

  AiSettings withKey(String key) => AiSettings(
    provider: provider,
    keys: {...keys, provider.id: key},
    models: models,
  );

  AiSettings withModel(String model) => AiSettings(
    provider: provider,
    keys: keys,
    models: {...models, provider.id: model},
  );

  AiSettings disconnect() => AiSettings(
    provider: provider,
    keys: {...keys}..remove(provider.id),
    models: {...models}..remove(provider.id),
  );

  factory AiSettings.fromJson(Data json) => AiSettings(
    provider: AiProvider.values.firstWhere((p) => p.id == json['provider']),
    keys: Map<String, String>.from(json['keys']),
    models: Map<String, String>.from(json['models']),
  );

  Data toJson() => {'provider': provider.id, 'keys': keys, 'models': models};
}

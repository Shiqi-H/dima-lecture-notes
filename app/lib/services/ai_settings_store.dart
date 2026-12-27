import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/ai_settings.dart';

// key 只存在手机的安全存储 (Keychain / Keystore) 里，不上传 Firestore
class AiSettingsStore {
  final storage = const FlutterSecureStorage();

  // 按账号分开存，平板可能两个人一起用
  Future<AiSettings> load(String userId) async {
    final text = await storage.read(key: 'ai_$userId');
    if (text == null) return const AiSettings();
    return AiSettings.fromJson(jsonDecode(text));
  }

  Future<void> save(String userId, AiSettings settings) async {
    final text = jsonEncode(settings.toJson());
    await storage.write(key: 'ai_$userId', value: text);
  }
}

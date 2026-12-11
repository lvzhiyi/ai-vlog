import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class HatchDraft {
  const HatchDraft({
    required this.step,
    this.name = '',
    this.city = '上海',
    this.gender = '女',
    this.ageDisplay = '24–28 岁',
    this.job = '自由插画师',
    this.archetype = 'relaxed_sarcastic',
    this.extroversion = 46,
    this.warmth = 68,
    this.chill = 84,
    this.humor = 78,
    this.promptLine = '',
    this.bio = '',
    this.catchphrases = const ['讲真', '先这样吧', '问题不大'],
    this.presetId = 'lin',
    this.appearance = '',
    this.avatarRefId,
    this.autoExpr = true,
    this.voiceId = 'Vivian',
    this.voiceProvider = 'qwen',
    this.voiceSpeed = 1.0,
    this.voicePitch = 0.0,
    this.hasPet = true,
    this.petName = '麻薯',
    this.petBreed = '银渐层',
    this.roomStyle = '木质复古书桌',
  });

  final int step;
  final String name;
  final String city;
  final String gender;
  final String ageDisplay;
  final String job;
  final String archetype;
  final int extroversion;
  final int warmth;
  final int chill;
  final int humor;
  final String promptLine;
  final String bio;
  final List<String> catchphrases;
  final String presetId;
  final String appearance;
  final String? avatarRefId;
  final bool autoExpr;
  final String voiceId;
  final String voiceProvider;
  final double voiceSpeed;
  final double voicePitch;
  final bool hasPet;
  final String petName;
  final String petBreed;
  final String roomStyle;

  Map<String, dynamic> toJson() => {
    'step': step,
    'name': name,
    'city': city,
    'gender': gender,
    'ageDisplay': ageDisplay,
    'job': job,
    'archetype': archetype,
    'extroversion': extroversion,
    'warmth': warmth,
    'chill': chill,
    'humor': humor,
    'promptLine': promptLine,
    'bio': bio,
    'catchphrases': catchphrases,
    'presetId': presetId,
    'appearance': appearance,
    'avatarRefId': avatarRefId,
    'autoExpr': autoExpr,
    'voiceId': voiceId,
    'voiceProvider': voiceProvider,
    'voiceSpeed': voiceSpeed,
    'voicePitch': voicePitch,
    'hasPet': hasPet,
    'petName': petName,
    'petBreed': petBreed,
    'roomStyle': roomStyle,
  };

  factory HatchDraft.fromJson(Map<String, dynamic> json) => HatchDraft(
    step: ((json['step'] as num?)?.toInt() ?? 1).clamp(1, 5),
    name: (json['name'] ?? '').toString(),
    city: (json['city'] ?? '上海').toString(),
    gender: (json['gender'] ?? '女').toString(),
    ageDisplay: (json['ageDisplay'] ?? '24–28 岁').toString(),
    job: (json['job'] ?? '自由插画师').toString(),
    archetype: (json['archetype'] ?? 'relaxed_sarcastic').toString(),
    extroversion: (json['extroversion'] as num?)?.toInt() ?? 46,
    warmth: (json['warmth'] as num?)?.toInt() ?? 68,
    chill: (json['chill'] as num?)?.toInt() ?? 84,
    humor: (json['humor'] as num?)?.toInt() ?? 78,
    promptLine: (json['promptLine'] ?? '').toString(),
    bio: (json['bio'] ?? '').toString(),
    catchphrases:
        (json['catchphrases'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const ['讲真', '先这样吧', '问题不大'],
    presetId: (json['presetId'] ?? 'lin').toString(),
    appearance: (json['appearance'] ?? '').toString(),
    avatarRefId: json['avatarRefId']?.toString(),
    autoExpr: json['autoExpr'] != false,
    voiceId: (json['voiceId'] ?? 'Vivian').toString(),
    voiceProvider: (json['voiceProvider'] ?? 'qwen').toString(),
    voiceSpeed: (json['voiceSpeed'] as num?)?.toDouble() ?? 1.0,
    voicePitch: (json['voicePitch'] as num?)?.toDouble() ?? 0.0,
    hasPet: json['hasPet'] != false,
    petName: (json['petName'] ?? '麻薯').toString(),
    petBreed: (json['petBreed'] ?? '银渐层').toString(),
    roomStyle: (json['roomStyle'] ?? '木质复古书桌').toString(),
  );
}

class PreferencesStore {
  // Preserve the existing key, value vocabulary and file paths across upgrades.
  static const avatarKey = 'creatorAvatar';
  static const apiBaseUrlKey = 'apiBaseUrl';
  static const hatchDraftKey = 'characterHatchDraft';

  Future<String?> readAvatar() async =>
      (await SharedPreferences.getInstance()).getString(avatarKey);

  Future<void> writeAvatar(String value) async {
    if (!await (await SharedPreferences.getInstance()).setString(
      avatarKey,
      value,
    )) {
      throw StateError('头像保存失败');
    }
  }

  Future<String?> readApiBaseUrl() async =>
      (await SharedPreferences.getInstance()).getString(apiBaseUrlKey);

  Future<void> writeApiBaseUrl(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      await prefs.remove(apiBaseUrlKey);
      return;
    }
    if (!await prefs.setString(apiBaseUrlKey, trimmed)) {
      throw StateError('服务器地址保存失败');
    }
  }

  Future<HatchDraft?> readHatchDraft() async {
    final raw = (await SharedPreferences.getInstance()).getString(hatchDraftKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HatchDraft.fromJson(decoded);
      }
      if (decoded is Map) {
        return HatchDraft.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> writeHatchDraft(HatchDraft? draft) async {
    final prefs = await SharedPreferences.getInstance();
    if (draft == null) {
      await prefs.remove(hatchDraftKey);
      return;
    }
    if (!await prefs.setString(hatchDraftKey, jsonEncode(draft.toJson()))) {
      throw StateError('孵化草稿保存失败');
    }
  }
}

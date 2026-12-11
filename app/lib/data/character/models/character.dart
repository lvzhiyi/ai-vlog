import 'package:freezed_annotation/freezed_annotation.dart';

part 'character.freezed.dart';
part 'character.g.dart';

@freezed
abstract class CharacterSummary with _$CharacterSummary {
  const CharacterSummary._();
  const factory CharacterSummary({
    required String id,
    required String name,
    required String city,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'voice_id') @Default('Vivian') String voiceId,
    @JsonKey(name: 'diary_version') @Default(1) int diaryVersion,
    @JsonKey(name: 'current_day_index') @Default(1) int currentDayIndex,
    @JsonKey(name: 'current_date') @Default('') String currentDate,
    @Default('') String weather,
    @JsonKey(name: 'temperature_c') @Default(20) int temperatureC,
    @JsonKey(name: 'pet_count') @Default(0) int petCount,
    @JsonKey(name: 'wardrobe_count') @Default(0) int wardrobeCount,
    @JsonKey(name: 'active_loop_count') @Default(0) int activeLoopCount,
  }) = _CharacterSummary;
  factory CharacterSummary.fromJson(Map<String, dynamic> json) =>
      _$CharacterSummaryFromJson(json);
}

@freezed
abstract class PetInfo with _$PetInfo {
  const PetInfo._();
  const factory PetInfo({
    @JsonKey(name: 'pet_id') @Default('') String petId,
    @Default('') String name,
    @Default('') String species,
    @JsonKey(name: 'recent_status') @Default('') String recentStatus,
  }) = _PetInfo;
  factory PetInfo.fromJson(Map<String, dynamic> json) =>
      _$PetInfoFromJson(json);
}

@freezed
abstract class WardrobeItem with _$WardrobeItem {
  const WardrobeItem._();
  const factory WardrobeItem({
    @JsonKey(name: 'item_id') @Default('') String itemId,
    @Default('top') String category,
    @Default('') String name,
    @JsonKey(name: 'visual_prompt_tag') @Default('') String visualPromptTag,
    @JsonKey(name: 'ref_image_uri') @Default('') String refImageUri,
    @JsonKey(name: 'wear_count') @Default(0) int wearCount,
    @JsonKey(name: 'last_worn_day') int? lastWornDay,
    @JsonKey(name: 'origin_note') @Default('') String originNote,
  }) = _WardrobeItem;
  factory WardrobeItem.fromJson(Map<String, dynamic> json) =>
      _$WardrobeItemFromJson(json);
}

@freezed
abstract class OpenLoopItem with _$OpenLoopItem {
  const OpenLoopItem._();
  const factory OpenLoopItem({
    @JsonKey(name: 'loop_id') @Default('') String loopId,
    @Default('') String title,
    @Default('active') String status,
    @JsonKey(name: 'created_day') @Default(1) int createdDay,
    @JsonKey(name: 'due_day_hint') int? dueDayHint,
    @Default('') String context,
  }) = _OpenLoopItem;
  factory OpenLoopItem.fromJson(Map<String, dynamic> json) =>
      _$OpenLoopItemFromJson(json);
}

@freezed
abstract class CharacterDetail with _$CharacterDetail {
  const CharacterDetail._();
  const factory CharacterDetail({
    required String id,
    required String name,
    required String city,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'voice_id') @Default('Vivian') String voiceId,
    @JsonKey(name: 'diary_version') @Default(1) int diaryVersion,
    @JsonKey(name: 'continuity_state')
    @Default({})
    Map<String, dynamic> continuityState,
  }) = _CharacterDetail;
  factory CharacterDetail.fromJson(Map<String, dynamic> json) =>
      _$CharacterDetailFromJson(json);
  int get currentDayIndex =>
      (continuityState['current_day_index'] as num?)?.toInt() ?? 1;

  Map<String, dynamic> get coreProfile =>
      (continuityState['core_profile'] as Map<String, dynamic>?) ?? const {};

  Map<String, dynamic> get environmentState =>
      (continuityState['environment_state'] as Map<String, dynamic>?) ??
      const {};

  String get occupation => (coreProfile['occupation'] as String?) ?? '';

  String get personaArchetype =>
      (coreProfile['persona_archetype'] as String?) ?? 'relaxed_sarcastic';

  String get bio => (coreProfile['bio'] as String?) ?? '';

  PersonalityAxes get personalityAxes {
    final raw = coreProfile['personality_axes'];
    return raw is Map<String, dynamic>
        ? PersonalityAxes.fromJson(raw)
        : raw is Map
        ? PersonalityAxes.fromJson(Map<String, dynamic>.from(raw))
        : const PersonalityAxes();
  }

  List<String> get personalityTraits =>
      ((coreProfile['personality_traits'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList();

  List<String> get catchphrases {
    final habits = coreProfile['speech_habits'];
    final list = habits is Map ? habits['catchphrases'] : null;
    return ((list as List<dynamic>?) ?? const [])
        .map((e) => e.toString())
        .where((s) => s.trim().isNotEmpty)
        .toList();
  }

  String get toneStyle {
    final habits = coreProfile['speech_habits'];
    return habits is Map ? (habits['tone_style'] as String?) ?? '' : '';
  }

  List<String> get worldviewTags =>
      ((coreProfile['worldview_tags'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList();

  String get appearancePromptTag {
    final anchors = coreProfile['visual_anchors'];
    return anchors is Map
        ? (anchors['appearance_prompt_tag'] as String?) ?? ''
        : '';
  }

  Map<String, ExpressionSheetItem> get expressionSheets {
    final anchors = coreProfile['visual_anchors'];
    final raw = anchors is Map ? anchors['expression_sheets'] : null;
    if (raw is! Map) return const {};
    final out = <String, ExpressionSheetItem>{};
    for (final entry in raw.entries) {
      if (entry.value is Map) {
        out[entry.key.toString()] = ExpressionSheetItem.fromJson(
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    }
    return out;
  }

  ExpressionSheetItem? expressionForKey(String key) => expressionSheets[key];

  String get preferredExpressionKey {
    final mood = physicalMood.toLowerCase();
    if (mood.contains('开心') ||
        mood.contains('好') ||
        mood.contains('笑') ||
        mood.contains('期待')) {
      return 'happy';
    }
    if (mood.contains('烦') ||
        mood.contains('气') ||
        mood.contains('吐槽') ||
        mood.contains('无语')) {
      return 'annoyed';
    }
    if (mood.contains('累') ||
        mood.contains('疲') ||
        mood.contains('困') ||
        mood.contains('难过') ||
        mood.contains('冷战')) {
      return 'sad';
    }
    return 'neutral';
  }

  String? get activeHeroImageUrl {
    final expr =
        expressionSheets[preferredExpressionKey] ??
        expressionSheets['neutral'];
    if (expr != null && expr.imageUrl.trim().isNotEmpty) {
      return expr.imageUrl;
    }
    return avatarUrl;
  }

  Map<String, dynamic> get voiceAnchor =>
      (coreProfile['voice_anchor'] as Map<String, dynamic>?) ?? const {};

  String get voiceProvider =>
      (voiceAnchor['provider'] as String?) ?? 'fish_audio';

  String get voiceRefAudioUri =>
      (voiceAnchor['ref_audio_uri'] as String?) ?? '';

  VoiceParams get voiceParams {
    final raw = voiceAnchor['params'];
    if (raw is Map<String, dynamic>) return VoiceParams.fromJson(raw);
    if (raw is Map) {
      return VoiceParams.fromJson(Map<String, dynamic>.from(raw));
    }
    return const VoiceParams();
  }

  bool get hasVoiceCloneRef =>
      voiceRefAudioUri.trim().isNotEmpty &&
      !voiceRefAudioUri.startsWith('oss://');

  String get currentDate => (environmentState['current_date'] as String?) ?? '';

  String get weather => (environmentState['weather'] as String?) ?? '';

  int get temperatureC =>
      (environmentState['temperature_c'] as num?)?.toInt() ?? 20;

  String get physicalMood =>
      (environmentState['physical_mood'] as String?) ?? '';

  List<PetInfo> get pets {
    final raw = (continuityState['pets'] as List<dynamic>?) ?? const [];
    return raw.map((e) => PetInfo.fromJson(e as Map<String, dynamic>)).toList();
  }

  String get primaryPetImageUrl {
    final raw = continuityState['pets'];
    if (raw is! List || raw.isEmpty || raw.first is! Map) return '';
    return ((raw.first as Map)['ref_image_uri'] ?? '').toString().trim();
  }

  String get primarySceneId {
    final anchors = coreProfile['visual_anchors'];
    final scenes = anchors is Map ? anchors['home_scenes'] : null;
    if (scenes is List && scenes.isNotEmpty && scenes.first is Map) {
      final id = ((scenes.first as Map)['scene_id'] ?? '').toString().trim();
      if (id.isNotEmpty) return id;
    }
    return 'room_main';
  }

  String get primarySceneImageUrl {
    final anchors = coreProfile['visual_anchors'];
    final scenes = anchors is Map ? anchors['home_scenes'] : null;
    if (scenes is! List || scenes.isEmpty || scenes.first is! Map) return '';
    return ((scenes.first as Map)['ref_image_uri'] ?? '').toString().trim();
  }

  List<WardrobeItem> get wardrobe {
    final raw =
        (continuityState['wardrobe_and_inventory'] as List<dynamic>?) ??
        const [];
    return raw
        .map((e) => WardrobeItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  List<OpenLoopItem> get openLoops {
    final episodic =
        (continuityState['episodic_memory'] as Map<String, dynamic>?) ??
        const {};
    final raw = (episodic['open_loops'] as List<dynamic>?) ?? const [];
    return raw
        .map((e) => OpenLoopItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class CharacterCreatePayload {
  final String name;
  final String ageDisplay;
  final String gender;
  final String city;
  final String occupation;
  final String? personaArchetype;
  final PersonalityAxes? personalityAxes;
  final String? bio;
  final List<String>? personalityTraits;
  final List<String>? catchphrases;
  final String? toneStyle;
  final List<String>? worldviewTags;
  final String? appearancePromptTag;
  final String? petName;
  final String voiceId;
  final String? voiceProvider;
  final VoiceParams? voiceParams;
  final String? avatarRefId;
  final bool syncWeather;

  const CharacterCreatePayload({
    required this.name,
    this.ageDisplay = '24岁',
    this.gender = 'female',
    required this.city,
    required this.occupation,
    this.personaArchetype,
    this.personalityAxes,
    this.bio,
    this.personalityTraits,
    this.catchphrases,
    this.toneStyle,
    this.worldviewTags,
    this.appearancePromptTag,
    this.petName,
    this.voiceId = 'Vivian',
    this.voiceProvider,
    this.voiceParams,
    this.avatarRefId,
    this.syncWeather = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age_display': ageDisplay,
      'gender': gender,
      'city': city,
      'occupation': occupation,
      if (personaArchetype != null && personaArchetype!.trim().isNotEmpty)
        'persona_archetype': personaArchetype,
      if (personalityAxes != null) 'personality_axes': personalityAxes!.toJson(),
      if (bio != null && bio!.trim().isNotEmpty) 'bio': bio,
      if (personalityTraits != null && personalityTraits!.isNotEmpty)
        'personality_traits': personalityTraits,
      if (catchphrases != null && catchphrases!.isNotEmpty)
        'catchphrases': catchphrases,
      if (toneStyle != null && toneStyle!.trim().isNotEmpty)
        'tone_style': toneStyle,
      if (worldviewTags != null && worldviewTags!.isNotEmpty)
        'worldview_tags': worldviewTags,
      if (appearancePromptTag != null &&
          appearancePromptTag!.trim().isNotEmpty)
        'appearance_prompt_tag': appearancePromptTag,
      if (petName != null && petName!.trim().isNotEmpty) 'pet_name': petName,
      'voice_id': voiceId,
      if (voiceProvider != null && voiceProvider!.trim().isNotEmpty)
        'voice_provider': voiceProvider,
      if (voiceParams != null) 'voice_params': voiceParams!.toJson(),
      if (avatarRefId != null && avatarRefId!.trim().isNotEmpty)
        'avatar_ref_id': avatarRefId,
      if (syncWeather) 'sync_weather': true,
    };
  }
}

class PersonalityAxes {
  const PersonalityAxes({
    this.extroversion = 48,
    this.warmth = 68,
    this.chill = 84,
    this.humor = 78,
  });

  final int extroversion;
  final int warmth;
  final int chill;
  final int humor;

  PersonalityAxes copyWith({
    int? extroversion,
    int? warmth,
    int? chill,
    int? humor,
  }) => PersonalityAxes(
    extroversion: extroversion ?? this.extroversion,
    warmth: warmth ?? this.warmth,
    chill: chill ?? this.chill,
    humor: humor ?? this.humor,
  );

  Map<String, int> toJson() => {
    'extroversion': extroversion,
    'warmth': warmth,
    'chill': chill,
    'humor': humor,
  };

  factory PersonalityAxes.fromJson(Map<String, dynamic> json) =>
      PersonalityAxes(
        extroversion: (json['extroversion'] as num?)?.toInt() ?? 48,
        warmth: (json['warmth'] as num?)?.toInt() ?? 68,
        chill: (json['chill'] as num?)?.toInt() ?? 84,
        humor: (json['humor'] as num?)?.toInt() ?? 78,
      );
}

class PersonaArchetype {
  const PersonaArchetype({
    required this.id,
    required this.name,
    required this.tagline,
    required this.defaultAxes,
    this.personalityTraits = const [],
    this.catchphrases = const [],
    this.toneStyle = '',
    this.worldviewTags = const [],
    this.recommendedVoiceIds = const [],
    this.defaultEmotion = 'neutral',
    this.auditionTemplate = '',
  });

  final String id;
  final String name;
  final String tagline;
  final PersonalityAxes defaultAxes;
  final List<String> personalityTraits;
  final List<String> catchphrases;
  final String toneStyle;
  final List<String> worldviewTags;
  final List<String> recommendedVoiceIds;
  final String defaultEmotion;
  final String auditionTemplate;

  factory PersonaArchetype.fromJson(Map<String, dynamic> json) =>
      PersonaArchetype(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        tagline: (json['tagline'] ?? '').toString(),
        defaultAxes: json['default_axes'] is Map
            ? PersonalityAxes.fromJson(
                Map<String, dynamic>.from(json['default_axes'] as Map),
              )
            : const PersonalityAxes(),
        personalityTraits:
            (json['personality_traits'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        catchphrases:
            (json['catchphrases'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        toneStyle: (json['tone_style'] ?? '').toString(),
        worldviewTags:
            (json['worldview_tags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        recommendedVoiceIds:
            (json['recommended_voice_ids'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        defaultEmotion: (json['default_emotion'] ?? 'neutral').toString(),
        auditionTemplate: (json['audition_template'] ?? '').toString(),
      );
}

class PersonaSuggestion {
  const PersonaSuggestion({
    required this.personaArchetype,
    required this.personalityAxes,
    required this.bio,
    required this.personalityTraits,
    required this.catchphrases,
    required this.toneStyle,
    required this.worldviewTags,
    required this.appearancePromptTag,
    required this.recommendedVoiceId,
    required this.auditionLine,
  });

  final String personaArchetype;
  final PersonalityAxes personalityAxes;
  final String bio;
  final List<String> personalityTraits;
  final List<String> catchphrases;
  final String toneStyle;
  final List<String> worldviewTags;
  final String appearancePromptTag;
  final String recommendedVoiceId;
  final String auditionLine;

  factory PersonaSuggestion.fromJson(Map<String, dynamic> json) =>
      PersonaSuggestion(
        personaArchetype: (json['persona_archetype'] ?? 'relaxed_sarcastic')
            .toString(),
        personalityAxes: json['personality_axes'] is Map
            ? PersonalityAxes.fromJson(
                Map<String, dynamic>.from(json['personality_axes'] as Map),
              )
            : const PersonalityAxes(),
        bio: (json['bio'] ?? '').toString(),
        personalityTraits:
            (json['personality_traits'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        catchphrases:
            (json['catchphrases'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        toneStyle: (json['tone_style'] ?? '').toString(),
        worldviewTags:
            (json['worldview_tags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        appearancePromptTag: (json['appearance_prompt_tag'] ?? '').toString(),
        recommendedVoiceId: (json['recommended_voice_id'] ?? 'Vivian')
            .toString(),
        auditionLine: (json['audition_line'] ?? '').toString(),
      );
}

class CharacterProfilePatch {
  const CharacterProfilePatch({
    this.ageDisplay,
    this.gender,
    this.city,
    this.occupation,
    this.personaArchetype,
    this.personalityAxes,
    this.bio,
    this.personalityTraits,
    this.catchphrases,
    this.toneStyle,
    this.worldviewTags,
    this.appearancePromptTag,
    this.hasPet,
    this.petName,
    this.petSpecies,
    this.voiceId,
    this.voiceProvider,
    this.voiceParams,
  });

  final String? ageDisplay;
  final String? gender;
  final String? city;
  final String? occupation;
  final String? personaArchetype;
  final PersonalityAxes? personalityAxes;
  final String? bio;
  final List<String>? personalityTraits;
  final List<String>? catchphrases;
  final String? toneStyle;
  final List<String>? worldviewTags;
  final String? appearancePromptTag;
  final bool? hasPet;
  final String? petName;
  final String? petSpecies;
  final String? voiceId;
  final String? voiceProvider;
  final VoiceParams? voiceParams;

  Map<String, dynamic> toJson() => {
    if (ageDisplay != null) 'age_display': ageDisplay,
    if (gender != null) 'gender': gender,
    if (city != null) 'city': city,
    if (occupation != null) 'occupation': occupation,
    if (personaArchetype != null) 'persona_archetype': personaArchetype,
    if (personalityAxes != null) 'personality_axes': personalityAxes!.toJson(),
    if (bio != null) 'bio': bio,
    if (personalityTraits != null) 'personality_traits': personalityTraits,
    if (catchphrases != null) 'catchphrases': catchphrases,
    if (toneStyle != null) 'tone_style': toneStyle,
    if (worldviewTags != null) 'worldview_tags': worldviewTags,
    if (appearancePromptTag != null)
      'appearance_prompt_tag': appearancePromptTag,
    if (hasPet != null) 'has_pet': hasPet,
    if (petName != null) 'pet_name': petName,
    if (petSpecies != null) 'pet_species': petSpecies,
    if (voiceId != null) 'voice_id': voiceId,
    if (voiceProvider != null) 'voice_provider': voiceProvider,
    if (voiceParams != null) 'voice_params': voiceParams!.toJson(),
  };
}

class ExpressionSheetItem {
  const ExpressionSheetItem({
    required this.key,
    required this.label,
    this.subtitle = '',
    this.imageUrl = '',
    this.prompt = '',
    this.backend = 'mock',
  });

  final String key;
  final String label;
  final String subtitle;
  final String imageUrl;
  final String prompt;
  final String backend;

  factory ExpressionSheetItem.fromJson(Map<String, dynamic> json) =>
      ExpressionSheetItem(
        key: (json['key'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        subtitle: (json['subtitle'] ?? '').toString(),
        imageUrl: (json['image_url'] ?? '').toString(),
        prompt: (json['prompt'] ?? '').toString(),
        backend: (json['backend'] ?? 'mock').toString(),
      );
}

class CharacterAssetJob {
  const CharacterAssetJob({
    required this.id,
    required this.characterId,
    required this.jobType,
    this.targetKeys = const [],
    this.backend = 'mock',
    required this.status,
    this.progress = 0,
    this.stageMessage = '',
    this.errorMessage,
  });

  final String id;
  final String characterId;
  final String jobType;
  final List<String> targetKeys;
  final String backend;
  final String status;
  final int progress;
  final String stageMessage;
  final String? errorMessage;

  bool get isTerminal => status == 'completed' || status == 'failed';

  factory CharacterAssetJob.fromJson(Map<String, dynamic> json) =>
      CharacterAssetJob(
        id: (json['id'] ?? '').toString(),
        characterId: (json['character_id'] ?? '').toString(),
        jobType: (json['job_type'] ?? 'expressions').toString(),
        targetKeys:
            (json['target_keys'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        backend: (json['backend'] ?? 'mock').toString(),
        status: (json['status'] ?? 'queued').toString(),
        progress: (json['progress'] as num?)?.toInt() ?? 0,
        stageMessage: (json['stage_message'] ?? '').toString(),
        errorMessage: json['error_message']?.toString(),
      );
}

class VoiceParams {
  const VoiceParams({
    this.speed = 1.0,
    this.pitchSemitones = 0.0,
    this.emotionIntensity = 0.65,
    this.breathiness = 0.5,
    this.roomReverb = 0.25,
    this.cloneReady = false,
  });

  final double speed;
  final double pitchSemitones;
  final double emotionIntensity;
  final double breathiness;
  final double roomReverb;
  final bool cloneReady;

  VoiceParams copyWith({
    double? speed,
    double? pitchSemitones,
    double? emotionIntensity,
    double? breathiness,
    double? roomReverb,
    bool? cloneReady,
  }) => VoiceParams(
    speed: speed ?? this.speed,
    pitchSemitones: pitchSemitones ?? this.pitchSemitones,
    emotionIntensity: emotionIntensity ?? this.emotionIntensity,
    breathiness: breathiness ?? this.breathiness,
    roomReverb: roomReverb ?? this.roomReverb,
    cloneReady: cloneReady ?? this.cloneReady,
  );

  Map<String, dynamic> toJson() => {
    'speed': speed,
    'pitch_semitones': pitchSemitones,
    'emotion_intensity': emotionIntensity,
    'breathiness': breathiness,
    'room_reverb': roomReverb,
    'clone_ready': cloneReady,
  };

  factory VoiceParams.fromJson(Map<String, dynamic> json) => VoiceParams(
    speed: (json['speed'] as num?)?.toDouble() ?? 1.0,
    pitchSemitones: (json['pitch_semitones'] as num?)?.toDouble() ?? 0.0,
    emotionIntensity: (json['emotion_intensity'] as num?)?.toDouble() ?? 0.65,
    breathiness: (json['breathiness'] as num?)?.toDouble() ?? 0.5,
    roomReverb: (json['room_reverb'] as num?)?.toDouble() ?? 0.25,
    cloneReady: json['clone_ready'] == true,
  );
}

class VoiceCatalogItem {
  const VoiceCatalogItem({
    required this.voiceId,
    required this.name,
    this.gender = 'female',
    this.ageRange = '',
    this.styleTags = const [],
    this.description = '',
    this.recommended = false,
    this.defaultParams = const VoiceParams(),
  });

  final String voiceId;
  final String name;
  final String gender;
  final String ageRange;
  final List<String> styleTags;
  final String description;
  final bool recommended;
  final VoiceParams defaultParams;

  factory VoiceCatalogItem.fromJson(Map<String, dynamic> json) =>
      VoiceCatalogItem(
        voiceId: (json['voice_id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        gender: (json['gender'] ?? 'female').toString(),
        ageRange: (json['age_range'] ?? '').toString(),
        styleTags:
            (json['style_tags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        description: (json['description'] ?? '').toString(),
        recommended: json['recommended'] == true,
        defaultParams: json['default_params'] is Map
            ? VoiceParams.fromJson(
                Map<String, dynamic>.from(json['default_params'] as Map),
              )
            : const VoiceParams(),
      );
}

class VoiceCatalog {
  const VoiceCatalog({
    required this.provider,
    this.cloudConfigured = false,
    this.fallbackEnabled = true,
    this.ready = true,
    this.voices = const [],
  });

  final String provider;
  final bool cloudConfigured;
  final bool fallbackEnabled;
  final bool ready;
  final List<VoiceCatalogItem> voices;

  factory VoiceCatalog.fromJson(Map<String, dynamic> json) => VoiceCatalog(
    provider: (json['provider'] ?? 'mock').toString(),
    cloudConfigured: json['cloud_configured'] == true,
    fallbackEnabled: json['fallback_enabled'] != false,
    ready: json['ready'] != false,
    voices:
        (json['voices'] as List<dynamic>?)
            ?.map(
              (e) => VoiceCatalogItem.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList() ??
        const [],
  );
}

class VoicePreviewResult {
  const VoicePreviewResult({
    required this.audioUrl,
    required this.durationSec,
    required this.providerUsed,
    required this.fallbackUsed,
    required this.voiceId,
    required this.emotion,
    required this.params,
  });

  final String audioUrl;
  final double durationSec;
  final String providerUsed;
  final bool fallbackUsed;
  final String voiceId;
  final String emotion;
  final VoiceParams params;

  factory VoicePreviewResult.fromJson(Map<String, dynamic> json) =>
      VoicePreviewResult(
        audioUrl: (json['audio_url'] ?? '').toString(),
        durationSec: (json['duration_sec'] as num?)?.toDouble() ?? 1.5,
        providerUsed: (json['provider_used'] ?? 'mock').toString(),
        fallbackUsed: json['fallback_used'] == true,
        voiceId: (json['voice_id'] ?? 'Vivian').toString(),
        emotion: (json['emotion'] ?? 'neutral').toString(),
        params: json['params'] is Map
            ? VoiceParams.fromJson(
                Map<String, dynamic>.from(json['params'] as Map),
              )
            : const VoiceParams(),
      );
}

class MediaLibraryCategory {
  const MediaLibraryCategory({required this.name, required this.count});
  final String name;
  final int count;

  factory MediaLibraryCategory.fromJson(Map<String, dynamic> json) =>
      MediaLibraryCategory(
        name: (json['name'] ?? '').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

class MediaLibraryItem {
  const MediaLibraryItem({
    required this.id,
    required this.category,
    required this.name,
    required this.thumbUrl,
    required this.imageUrl,
    this.seasonFit = const [],
  });
  final String id;
  final String category;
  final String name;
  final String thumbUrl;
  final String imageUrl;
  final List<String> seasonFit;

  factory MediaLibraryItem.fromJson(Map<String, dynamic> json) =>
      MediaLibraryItem(
        id: (json['id'] ?? '').toString(),
        category: (json['category'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        thumbUrl: (json['thumb_url'] ?? '').toString(),
        imageUrl: (json['image_url'] ?? '').toString(),
        seasonFit:
            (json['season_fit'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}

class MediaLibraryPage {
  const MediaLibraryPage({
    required this.categories,
    required this.total,
    required this.offset,
    required this.limit,
    required this.items,
  });
  final List<MediaLibraryCategory> categories;
  final int total;
  final int offset;
  final int limit;
  final List<MediaLibraryItem> items;

  factory MediaLibraryPage.fromJson(Map<String, dynamic> json) =>
      MediaLibraryPage(
        categories:
            (json['categories'] as List<dynamic>?)
                ?.map(
                  (e) =>
                      MediaLibraryCategory.fromJson(e as Map<String, dynamic>),
                )
                .toList() ??
            const [],
        total: (json['total'] as num?)?.toInt() ?? 0,
        offset: (json['offset'] as num?)?.toInt() ?? 0,
        limit: (json['limit'] as num?)?.toInt() ?? 36,
        items:
            (json['items'] as List<dynamic>?)
                ?.map(
                  (e) => MediaLibraryItem.fromJson(e as Map<String, dynamic>),
                )
                .toList() ??
            const [],
      );
}

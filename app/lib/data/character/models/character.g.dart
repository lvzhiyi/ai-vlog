// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CharacterSummary _$CharacterSummaryFromJson(Map<String, dynamic> json) =>
    _CharacterSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      city: json['city'] as String,
      avatarUrl: json['avatar_url'] as String?,
      voiceId: json['voice_id'] as String? ?? 'Vivian',
      diaryVersion: (json['diary_version'] as num?)?.toInt() ?? 1,
      currentDayIndex: (json['current_day_index'] as num?)?.toInt() ?? 1,
      currentDate: json['current_date'] as String? ?? '',
      weather: json['weather'] as String? ?? '',
      temperatureC: (json['temperature_c'] as num?)?.toInt() ?? 20,
      petCount: (json['pet_count'] as num?)?.toInt() ?? 0,
      wardrobeCount: (json['wardrobe_count'] as num?)?.toInt() ?? 0,
      activeLoopCount: (json['active_loop_count'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$CharacterSummaryToJson(_CharacterSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'city': instance.city,
      'avatar_url': instance.avatarUrl,
      'voice_id': instance.voiceId,
      'diary_version': instance.diaryVersion,
      'current_day_index': instance.currentDayIndex,
      'current_date': instance.currentDate,
      'weather': instance.weather,
      'temperature_c': instance.temperatureC,
      'pet_count': instance.petCount,
      'wardrobe_count': instance.wardrobeCount,
      'active_loop_count': instance.activeLoopCount,
    };

_PetInfo _$PetInfoFromJson(Map<String, dynamic> json) => _PetInfo(
  petId: json['pet_id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  species: json['species'] as String? ?? '',
  recentStatus: json['recent_status'] as String? ?? '',
);

Map<String, dynamic> _$PetInfoToJson(_PetInfo instance) => <String, dynamic>{
  'pet_id': instance.petId,
  'name': instance.name,
  'species': instance.species,
  'recent_status': instance.recentStatus,
};

_WardrobeItem _$WardrobeItemFromJson(Map<String, dynamic> json) =>
    _WardrobeItem(
      itemId: json['item_id'] as String? ?? '',
      category: json['category'] as String? ?? 'top',
      name: json['name'] as String? ?? '',
      visualPromptTag: json['visual_prompt_tag'] as String? ?? '',
      refImageUri: json['ref_image_uri'] as String? ?? '',
      wearCount: (json['wear_count'] as num?)?.toInt() ?? 0,
      lastWornDay: (json['last_worn_day'] as num?)?.toInt(),
      originNote: json['origin_note'] as String? ?? '',
    );

Map<String, dynamic> _$WardrobeItemToJson(_WardrobeItem instance) =>
    <String, dynamic>{
      'item_id': instance.itemId,
      'category': instance.category,
      'name': instance.name,
      'visual_prompt_tag': instance.visualPromptTag,
      'ref_image_uri': instance.refImageUri,
      'wear_count': instance.wearCount,
      'last_worn_day': instance.lastWornDay,
      'origin_note': instance.originNote,
    };

_OpenLoopItem _$OpenLoopItemFromJson(Map<String, dynamic> json) =>
    _OpenLoopItem(
      loopId: json['loop_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      createdDay: (json['created_day'] as num?)?.toInt() ?? 1,
      dueDayHint: (json['due_day_hint'] as num?)?.toInt(),
      context: json['context'] as String? ?? '',
    );

Map<String, dynamic> _$OpenLoopItemToJson(_OpenLoopItem instance) =>
    <String, dynamic>{
      'loop_id': instance.loopId,
      'title': instance.title,
      'status': instance.status,
      'created_day': instance.createdDay,
      'due_day_hint': instance.dueDayHint,
      'context': instance.context,
    };

_CharacterDetail _$CharacterDetailFromJson(Map<String, dynamic> json) =>
    _CharacterDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      city: json['city'] as String,
      avatarUrl: json['avatar_url'] as String?,
      voiceId: json['voice_id'] as String? ?? 'Vivian',
      diaryVersion: (json['diary_version'] as num?)?.toInt() ?? 1,
      continuityState:
          json['continuity_state'] as Map<String, dynamic>? ?? const {},
    );

Map<String, dynamic> _$CharacterDetailToJson(_CharacterDetail instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'city': instance.city,
      'avatar_url': instance.avatarUrl,
      'voice_id': instance.voiceId,
      'diary_version': instance.diaryVersion,
      'continuity_state': instance.continuityState,
    };

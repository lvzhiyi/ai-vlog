// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diary_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VlogShot _$VlogShotFromJson(Map<String, dynamic> json) => _VlogShot(
  shotIndex: (json['shot_index'] as num?)?.toInt() ?? 1,
  shotType: json['shot_type'] as String? ?? 'selfie_talking',
  durationSec: (json['duration_sec'] as num?)?.toDouble() ?? 5.0,
  cameraRig: json['camera_rig'] as String? ?? 'handheld_front_cam',
  sceneAnchorId: json['scene_anchor_id'] as String? ?? 'scene_desk_01',
  refAssetIds: json['ref_asset_ids'] == null
      ? const []
      : _stringIds(json['ref_asset_ids'] as List?),
  visualGenerationPrompt: json['visual_generation_prompt'] as String? ?? '',
  dialogueWithTags: json['dialogue_with_tags'] as String? ?? '',
  ttsEmotion: json['tts_emotion'] as String? ?? 'warm',
  ambientSfx: json['ambient_sfx'] as String? ?? 'room_tone_quiet_rain',
  subtitleText: json['subtitle_text'] as String? ?? '',
  keyframeUrl: json['keyframe_url'] as String?,
);

Map<String, dynamic> _$VlogShotToJson(_VlogShot instance) => <String, dynamic>{
  'shot_index': instance.shotIndex,
  'shot_type': instance.shotType,
  'duration_sec': instance.durationSec,
  'camera_rig': instance.cameraRig,
  'scene_anchor_id': instance.sceneAnchorId,
  'ref_asset_ids': instance.refAssetIds,
  'visual_generation_prompt': instance.visualGenerationPrompt,
  'dialogue_with_tags': instance.dialogueWithTags,
  'tts_emotion': instance.ttsEmotion,
  'ambient_sfx': instance.ambientSfx,
  'subtitle_text': instance.subtitleText,
  'keyframe_url': instance.keyframeUrl,
};

_DiaryEntry _$DiaryEntryFromJson(Map<String, dynamic> json) => _DiaryEntry(
  id: json['id'] as String,
  characterId: json['character_id'] as String,
  dayIndex: (json['day_index'] as num?)?.toInt() ?? 1,
  entryDate: json['entry_date'] as String? ?? '',
  title: json['title'] as String? ?? '',
  userInput: json['user_input'] as String? ?? '',
  status: json['status'] as String? ?? 'draft',
  shots:
      (json['shots'] as List<dynamic>?)
          ?.map((e) => VlogShot.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  proposedDiff: json['proposed_diff'] as Map<String, dynamic>? ?? const {},
  selectedOutfitIds: json['selected_outfit_ids'] == null
      ? const []
      : _stringIds(json['selected_outfit_ids'] as List?),
  storyboardPath: json['storyboard_path'] as String?,
  videoUrl: json['video_url'] as String?,
);

Map<String, dynamic> _$DiaryEntryToJson(_DiaryEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'character_id': instance.characterId,
      'day_index': instance.dayIndex,
      'entry_date': instance.entryDate,
      'title': instance.title,
      'user_input': instance.userInput,
      'status': instance.status,
      'shots': instance.shots.map((e) => e.toJson()).toList(),
      'proposed_diff': instance.proposedDiff,
      'selected_outfit_ids': instance.selectedOutfitIds,
      'storyboard_path': instance.storyboardPath,
      'video_url': instance.videoUrl,
    };

_RenderJob _$RenderJobFromJson(Map<String, dynamic> json) => _RenderJob(
  id: json['id'] as String,
  entryId: json['entry_id'] as String,
  backend: json['backend'] as String? ?? 'mock',
  status: json['status'] as String? ?? 'queued',
  progress: (json['progress'] as num?)?.toInt() ?? 0,
  stageMessage: json['stage_message'] as String? ?? '',
  outputVideoUrl: json['output_video_url'] as String?,
  errorMessage: json['error_message'] as String?,
);

Map<String, dynamic> _$RenderJobToJson(_RenderJob instance) =>
    <String, dynamic>{
      'id': instance.id,
      'entry_id': instance.entryId,
      'backend': instance.backend,
      'status': instance.status,
      'progress': instance.progress,
      'stage_message': instance.stageMessage,
      'output_video_url': instance.outputVideoUrl,
      'error_message': instance.errorMessage,
    };

import 'package:freezed_annotation/freezed_annotation.dart';

part 'diary_entry.freezed.dart';
part 'diary_entry.g.dart';

@freezed
abstract class VlogShot with _$VlogShot {
  const VlogShot._();
  const factory VlogShot({
    @JsonKey(name: 'shot_index') @Default(1) int shotIndex,
    @JsonKey(name: 'shot_type') @Default('selfie_talking') String shotType,
    @JsonKey(name: 'duration_sec') @Default(5.0) double durationSec,
    @JsonKey(name: 'camera_rig')
    @Default('handheld_front_cam')
    String cameraRig,
    @JsonKey(name: 'scene_anchor_id')
    @Default('scene_desk_01')
    String sceneAnchorId,
    @JsonKey(name: 'ref_asset_ids', fromJson: _stringIds)
    @Default([])
    List<String> refAssetIds,
    @JsonKey(name: 'visual_generation_prompt')
    @Default('')
    String visualGenerationPrompt,
    @JsonKey(name: 'dialogue_with_tags') @Default('') String dialogueWithTags,
    @JsonKey(name: 'tts_emotion') @Default('warm') String ttsEmotion,
    @JsonKey(name: 'ambient_sfx')
    @Default('room_tone_quiet_rain')
    String ambientSfx,
    @JsonKey(name: 'subtitle_text') @Default('') String subtitleText,
    @JsonKey(name: 'keyframe_url') String? keyframeUrl,
  }) = _VlogShot;
  factory VlogShot.fromJson(Map<String, dynamic> json) =>
      _$VlogShotFromJson(json);
}

@freezed
abstract class DiaryEntry with _$DiaryEntry {
  const DiaryEntry._();
  const factory DiaryEntry({
    required String id,
    @JsonKey(name: 'character_id') required String characterId,
    @JsonKey(name: 'day_index') @Default(1) int dayIndex,
    @JsonKey(name: 'entry_date') @Default('') String entryDate,
    @Default('') String title,
    @JsonKey(name: 'user_input') @Default('') String userInput,
    @Default('draft') String status,
    @Default([]) List<VlogShot> shots,
    @JsonKey(name: 'proposed_diff')
    @Default({})
    Map<String, dynamic> proposedDiff,
    @JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds)
    @Default([])
    List<String> selectedOutfitIds,
    @JsonKey(name: 'storyboard_path') String? storyboardPath,
    @JsonKey(name: 'video_url') String? videoUrl,
  }) = _DiaryEntry;
  factory DiaryEntry.fromJson(Map<String, dynamic> json) =>
      _$DiaryEntryFromJson(json);
  String get diffSummary => (proposedDiff['new_day_summary'] as String?) ?? '';

  double get totalDurationSec =>
      shots.fold(0.0, (acc, shot) => acc + shot.durationSec);

  String? get coverImageUrl {
    for (final shot in shots) {
      final kf = shot.keyframeUrl?.trim();
      if (kf != null && kf.isNotEmpty) return kf;
    }
    return null;
  }
}

@freezed
abstract class RenderJob with _$RenderJob {
  const RenderJob._();
  const factory RenderJob({
    required String id,
    @JsonKey(name: 'entry_id') required String entryId,
    @Default('mock') String backend,
    @Default('queued') String status,
    @Default(0) int progress,
    @JsonKey(name: 'stage_message') @Default('') String stageMessage,
    @JsonKey(name: 'output_video_url') String? outputVideoUrl,
    @JsonKey(name: 'error_message') String? errorMessage,
  }) = _RenderJob;
  factory RenderJob.fromJson(Map<String, dynamic> json) =>
      _$RenderJobFromJson(json);
  bool get isDone => status == 'completed' || status == 'failed';
}

List<String> _stringIds(List<dynamic>? ids) =>
    ids?.map((e) => e.toString()).toList() ?? const [];

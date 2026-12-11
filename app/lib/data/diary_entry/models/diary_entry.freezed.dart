// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'diary_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VlogShot {

@JsonKey(name: 'shot_index') int get shotIndex;@JsonKey(name: 'shot_type') String get shotType;@JsonKey(name: 'duration_sec') double get durationSec;@JsonKey(name: 'camera_rig') String get cameraRig;@JsonKey(name: 'scene_anchor_id') String get sceneAnchorId;@JsonKey(name: 'ref_asset_ids', fromJson: _stringIds) List<String> get refAssetIds;@JsonKey(name: 'visual_generation_prompt') String get visualGenerationPrompt;@JsonKey(name: 'dialogue_with_tags') String get dialogueWithTags;@JsonKey(name: 'tts_emotion') String get ttsEmotion;@JsonKey(name: 'ambient_sfx') String get ambientSfx;@JsonKey(name: 'subtitle_text') String get subtitleText;@JsonKey(name: 'keyframe_url') String? get keyframeUrl;
/// Create a copy of VlogShot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VlogShotCopyWith<VlogShot> get copyWith => _$VlogShotCopyWithImpl<VlogShot>(this as VlogShot, _$identity);

  /// Serializes this VlogShot to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VlogShot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VlogShot&&(identical(other.shotIndex, _this.shotIndex) || other.shotIndex == _this.shotIndex)&&(identical(other.shotType, _this.shotType) || other.shotType == _this.shotType)&&(identical(other.durationSec, _this.durationSec) || other.durationSec == _this.durationSec)&&(identical(other.cameraRig, _this.cameraRig) || other.cameraRig == _this.cameraRig)&&(identical(other.sceneAnchorId, _this.sceneAnchorId) || other.sceneAnchorId == _this.sceneAnchorId)&&const DeepCollectionEquality().equals(other.refAssetIds, _this.refAssetIds)&&(identical(other.visualGenerationPrompt, _this.visualGenerationPrompt) || other.visualGenerationPrompt == _this.visualGenerationPrompt)&&(identical(other.dialogueWithTags, _this.dialogueWithTags) || other.dialogueWithTags == _this.dialogueWithTags)&&(identical(other.ttsEmotion, _this.ttsEmotion) || other.ttsEmotion == _this.ttsEmotion)&&(identical(other.ambientSfx, _this.ambientSfx) || other.ambientSfx == _this.ambientSfx)&&(identical(other.subtitleText, _this.subtitleText) || other.subtitleText == _this.subtitleText)&&(identical(other.keyframeUrl, _this.keyframeUrl) || other.keyframeUrl == _this.keyframeUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VlogShot;
  return Object.hash(runtimeType,_this.shotIndex,_this.shotType,_this.durationSec,_this.cameraRig,_this.sceneAnchorId,const DeepCollectionEquality().hash(_this.refAssetIds),_this.visualGenerationPrompt,_this.dialogueWithTags,_this.ttsEmotion,_this.ambientSfx,_this.subtitleText,_this.keyframeUrl);
}

@override
String toString() {
  final _this = this as VlogShot;
  return 'VlogShot(shotIndex: ${_this.shotIndex}, shotType: ${_this.shotType}, durationSec: ${_this.durationSec}, cameraRig: ${_this.cameraRig}, sceneAnchorId: ${_this.sceneAnchorId}, refAssetIds: ${_this.refAssetIds}, visualGenerationPrompt: ${_this.visualGenerationPrompt}, dialogueWithTags: ${_this.dialogueWithTags}, ttsEmotion: ${_this.ttsEmotion}, ambientSfx: ${_this.ambientSfx}, subtitleText: ${_this.subtitleText}, keyframeUrl: ${_this.keyframeUrl})';
}


}

/// @nodoc
abstract mixin class $VlogShotCopyWith<$Res>  {
  factory $VlogShotCopyWith(VlogShot value, $Res Function(VlogShot) _then) = _$VlogShotCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'shot_index') int shotIndex,@JsonKey(name: 'shot_type') String shotType,@JsonKey(name: 'duration_sec') double durationSec,@JsonKey(name: 'camera_rig') String cameraRig,@JsonKey(name: 'scene_anchor_id') String sceneAnchorId,@JsonKey(name: 'ref_asset_ids', fromJson: _stringIds) List<String> refAssetIds,@JsonKey(name: 'visual_generation_prompt') String visualGenerationPrompt,@JsonKey(name: 'dialogue_with_tags') String dialogueWithTags,@JsonKey(name: 'tts_emotion') String ttsEmotion,@JsonKey(name: 'ambient_sfx') String ambientSfx,@JsonKey(name: 'subtitle_text') String subtitleText,@JsonKey(name: 'keyframe_url') String? keyframeUrl
});




}
/// @nodoc
class _$VlogShotCopyWithImpl<$Res>
    implements $VlogShotCopyWith<$Res> {
  _$VlogShotCopyWithImpl(this._self, this._then);

  final VlogShot _self;
  final $Res Function(VlogShot) _then;

/// Create a copy of VlogShot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? shotIndex = null,Object? shotType = null,Object? durationSec = null,Object? cameraRig = null,Object? sceneAnchorId = null,Object? refAssetIds = null,Object? visualGenerationPrompt = null,Object? dialogueWithTags = null,Object? ttsEmotion = null,Object? ambientSfx = null,Object? subtitleText = null,Object? keyframeUrl = freezed,}) {
  return _then(VlogShot(
shotIndex: null == shotIndex ? _self.shotIndex : shotIndex // ignore: cast_nullable_to_non_nullable
as int,shotType: null == shotType ? _self.shotType : shotType // ignore: cast_nullable_to_non_nullable
as String,durationSec: null == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as double,cameraRig: null == cameraRig ? _self.cameraRig : cameraRig // ignore: cast_nullable_to_non_nullable
as String,sceneAnchorId: null == sceneAnchorId ? _self.sceneAnchorId : sceneAnchorId // ignore: cast_nullable_to_non_nullable
as String,refAssetIds: null == refAssetIds ? _self.refAssetIds : refAssetIds // ignore: cast_nullable_to_non_nullable
as List<String>,visualGenerationPrompt: null == visualGenerationPrompt ? _self.visualGenerationPrompt : visualGenerationPrompt // ignore: cast_nullable_to_non_nullable
as String,dialogueWithTags: null == dialogueWithTags ? _self.dialogueWithTags : dialogueWithTags // ignore: cast_nullable_to_non_nullable
as String,ttsEmotion: null == ttsEmotion ? _self.ttsEmotion : ttsEmotion // ignore: cast_nullable_to_non_nullable
as String,ambientSfx: null == ambientSfx ? _self.ambientSfx : ambientSfx // ignore: cast_nullable_to_non_nullable
as String,subtitleText: null == subtitleText ? _self.subtitleText : subtitleText // ignore: cast_nullable_to_non_nullable
as String,keyframeUrl: freezed == keyframeUrl ? _self.keyframeUrl : keyframeUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [VlogShot].
extension VlogShotPatterns on VlogShot {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VlogShot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VlogShot() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VlogShot value)  $default,){
final _that = this;
switch (_that) {
case _VlogShot():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VlogShot value)?  $default,){
final _that = this;
switch (_that) {
case _VlogShot() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'shot_index')  int shotIndex, @JsonKey(name: 'shot_type')  String shotType, @JsonKey(name: 'duration_sec')  double durationSec, @JsonKey(name: 'camera_rig')  String cameraRig, @JsonKey(name: 'scene_anchor_id')  String sceneAnchorId, @JsonKey(name: 'ref_asset_ids', fromJson: _stringIds)  List<String> refAssetIds, @JsonKey(name: 'visual_generation_prompt')  String visualGenerationPrompt, @JsonKey(name: 'dialogue_with_tags')  String dialogueWithTags, @JsonKey(name: 'tts_emotion')  String ttsEmotion, @JsonKey(name: 'ambient_sfx')  String ambientSfx, @JsonKey(name: 'subtitle_text')  String subtitleText, @JsonKey(name: 'keyframe_url')  String? keyframeUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VlogShot() when $default != null:
return $default(_that.shotIndex,_that.shotType,_that.durationSec,_that.cameraRig,_that.sceneAnchorId,_that.refAssetIds,_that.visualGenerationPrompt,_that.dialogueWithTags,_that.ttsEmotion,_that.ambientSfx,_that.subtitleText,_that.keyframeUrl);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'shot_index')  int shotIndex, @JsonKey(name: 'shot_type')  String shotType, @JsonKey(name: 'duration_sec')  double durationSec, @JsonKey(name: 'camera_rig')  String cameraRig, @JsonKey(name: 'scene_anchor_id')  String sceneAnchorId, @JsonKey(name: 'ref_asset_ids', fromJson: _stringIds)  List<String> refAssetIds, @JsonKey(name: 'visual_generation_prompt')  String visualGenerationPrompt, @JsonKey(name: 'dialogue_with_tags')  String dialogueWithTags, @JsonKey(name: 'tts_emotion')  String ttsEmotion, @JsonKey(name: 'ambient_sfx')  String ambientSfx, @JsonKey(name: 'subtitle_text')  String subtitleText, @JsonKey(name: 'keyframe_url')  String? keyframeUrl)  $default,) {final _that = this;
switch (_that) {
case _VlogShot():
return $default(_that.shotIndex,_that.shotType,_that.durationSec,_that.cameraRig,_that.sceneAnchorId,_that.refAssetIds,_that.visualGenerationPrompt,_that.dialogueWithTags,_that.ttsEmotion,_that.ambientSfx,_that.subtitleText,_that.keyframeUrl);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'shot_index')  int shotIndex, @JsonKey(name: 'shot_type')  String shotType, @JsonKey(name: 'duration_sec')  double durationSec, @JsonKey(name: 'camera_rig')  String cameraRig, @JsonKey(name: 'scene_anchor_id')  String sceneAnchorId, @JsonKey(name: 'ref_asset_ids', fromJson: _stringIds)  List<String> refAssetIds, @JsonKey(name: 'visual_generation_prompt')  String visualGenerationPrompt, @JsonKey(name: 'dialogue_with_tags')  String dialogueWithTags, @JsonKey(name: 'tts_emotion')  String ttsEmotion, @JsonKey(name: 'ambient_sfx')  String ambientSfx, @JsonKey(name: 'subtitle_text')  String subtitleText, @JsonKey(name: 'keyframe_url')  String? keyframeUrl)?  $default,) {final _that = this;
switch (_that) {
case _VlogShot() when $default != null:
return $default(_that.shotIndex,_that.shotType,_that.durationSec,_that.cameraRig,_that.sceneAnchorId,_that.refAssetIds,_that.visualGenerationPrompt,_that.dialogueWithTags,_that.ttsEmotion,_that.ambientSfx,_that.subtitleText,_that.keyframeUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VlogShot extends VlogShot {
  const _VlogShot({@JsonKey(name: 'shot_index') this.shotIndex = 1, @JsonKey(name: 'shot_type') this.shotType = 'selfie_talking', @JsonKey(name: 'duration_sec') this.durationSec = 5.0, @JsonKey(name: 'camera_rig') this.cameraRig = 'handheld_front_cam', @JsonKey(name: 'scene_anchor_id') this.sceneAnchorId = 'scene_desk_01', @JsonKey(name: 'ref_asset_ids', fromJson: _stringIds)  List<String> refAssetIds = const [], @JsonKey(name: 'visual_generation_prompt') this.visualGenerationPrompt = '', @JsonKey(name: 'dialogue_with_tags') this.dialogueWithTags = '', @JsonKey(name: 'tts_emotion') this.ttsEmotion = 'warm', @JsonKey(name: 'ambient_sfx') this.ambientSfx = 'room_tone_quiet_rain', @JsonKey(name: 'subtitle_text') this.subtitleText = '', @JsonKey(name: 'keyframe_url') this.keyframeUrl}): _refAssetIds = refAssetIds,super._();
  factory _VlogShot.fromJson(Map<String, dynamic> json) => _$VlogShotFromJson(json);

@override@JsonKey(name: 'shot_index') final  int shotIndex;
@override@JsonKey(name: 'shot_type') final  String shotType;
@override@JsonKey(name: 'duration_sec') final  double durationSec;
@override@JsonKey(name: 'camera_rig') final  String cameraRig;
@override@JsonKey(name: 'scene_anchor_id') final  String sceneAnchorId;
 final  List<String> _refAssetIds;
@override@JsonKey(name: 'ref_asset_ids', fromJson: _stringIds) List<String> get refAssetIds {
  if (_refAssetIds is EqualUnmodifiableListView) return _refAssetIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_refAssetIds);
}

@override@JsonKey(name: 'visual_generation_prompt') final  String visualGenerationPrompt;
@override@JsonKey(name: 'dialogue_with_tags') final  String dialogueWithTags;
@override@JsonKey(name: 'tts_emotion') final  String ttsEmotion;
@override@JsonKey(name: 'ambient_sfx') final  String ambientSfx;
@override@JsonKey(name: 'subtitle_text') final  String subtitleText;
@override@JsonKey(name: 'keyframe_url') final  String? keyframeUrl;

/// Create a copy of VlogShot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VlogShotCopyWith<_VlogShot> get copyWith => __$VlogShotCopyWithImpl<_VlogShot>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VlogShotToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VlogShot&&(identical(other.shotIndex, shotIndex) || other.shotIndex == shotIndex)&&(identical(other.shotType, shotType) || other.shotType == shotType)&&(identical(other.durationSec, durationSec) || other.durationSec == durationSec)&&(identical(other.cameraRig, cameraRig) || other.cameraRig == cameraRig)&&(identical(other.sceneAnchorId, sceneAnchorId) || other.sceneAnchorId == sceneAnchorId)&&const DeepCollectionEquality().equals(other.refAssetIds, _refAssetIds)&&(identical(other.visualGenerationPrompt, visualGenerationPrompt) || other.visualGenerationPrompt == visualGenerationPrompt)&&(identical(other.dialogueWithTags, dialogueWithTags) || other.dialogueWithTags == dialogueWithTags)&&(identical(other.ttsEmotion, ttsEmotion) || other.ttsEmotion == ttsEmotion)&&(identical(other.ambientSfx, ambientSfx) || other.ambientSfx == ambientSfx)&&(identical(other.subtitleText, subtitleText) || other.subtitleText == subtitleText)&&(identical(other.keyframeUrl, keyframeUrl) || other.keyframeUrl == keyframeUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,shotIndex,shotType,durationSec,cameraRig,sceneAnchorId,const DeepCollectionEquality().hash(_refAssetIds),visualGenerationPrompt,dialogueWithTags,ttsEmotion,ambientSfx,subtitleText,keyframeUrl);
}

@override
String toString() {
    return 'VlogShot(shotIndex: $shotIndex, shotType: $shotType, durationSec: $durationSec, cameraRig: $cameraRig, sceneAnchorId: $sceneAnchorId, refAssetIds: $refAssetIds, visualGenerationPrompt: $visualGenerationPrompt, dialogueWithTags: $dialogueWithTags, ttsEmotion: $ttsEmotion, ambientSfx: $ambientSfx, subtitleText: $subtitleText, keyframeUrl: $keyframeUrl)';
}


}

/// @nodoc
abstract mixin class _$VlogShotCopyWith<$Res> implements $VlogShotCopyWith<$Res> {
  factory _$VlogShotCopyWith(_VlogShot value, $Res Function(_VlogShot) _then) = __$VlogShotCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'shot_index') int shotIndex,@JsonKey(name: 'shot_type') String shotType,@JsonKey(name: 'duration_sec') double durationSec,@JsonKey(name: 'camera_rig') String cameraRig,@JsonKey(name: 'scene_anchor_id') String sceneAnchorId,@JsonKey(name: 'ref_asset_ids', fromJson: _stringIds) List<String> refAssetIds,@JsonKey(name: 'visual_generation_prompt') String visualGenerationPrompt,@JsonKey(name: 'dialogue_with_tags') String dialogueWithTags,@JsonKey(name: 'tts_emotion') String ttsEmotion,@JsonKey(name: 'ambient_sfx') String ambientSfx,@JsonKey(name: 'subtitle_text') String subtitleText,@JsonKey(name: 'keyframe_url') String? keyframeUrl
});




}
/// @nodoc
class __$VlogShotCopyWithImpl<$Res>
    implements _$VlogShotCopyWith<$Res> {
  __$VlogShotCopyWithImpl(this._self, this._then);

  final _VlogShot _self;
  final $Res Function(_VlogShot) _then;

/// Create a copy of VlogShot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? shotIndex = null,Object? shotType = null,Object? durationSec = null,Object? cameraRig = null,Object? sceneAnchorId = null,Object? refAssetIds = null,Object? visualGenerationPrompt = null,Object? dialogueWithTags = null,Object? ttsEmotion = null,Object? ambientSfx = null,Object? subtitleText = null,Object? keyframeUrl = freezed,}) {
  return _then(_VlogShot(
shotIndex: null == shotIndex ? _self.shotIndex : shotIndex // ignore: cast_nullable_to_non_nullable
as int,shotType: null == shotType ? _self.shotType : shotType // ignore: cast_nullable_to_non_nullable
as String,durationSec: null == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as double,cameraRig: null == cameraRig ? _self.cameraRig : cameraRig // ignore: cast_nullable_to_non_nullable
as String,sceneAnchorId: null == sceneAnchorId ? _self.sceneAnchorId : sceneAnchorId // ignore: cast_nullable_to_non_nullable
as String,refAssetIds: null == refAssetIds ? _self._refAssetIds : refAssetIds // ignore: cast_nullable_to_non_nullable
as List<String>,visualGenerationPrompt: null == visualGenerationPrompt ? _self.visualGenerationPrompt : visualGenerationPrompt // ignore: cast_nullable_to_non_nullable
as String,dialogueWithTags: null == dialogueWithTags ? _self.dialogueWithTags : dialogueWithTags // ignore: cast_nullable_to_non_nullable
as String,ttsEmotion: null == ttsEmotion ? _self.ttsEmotion : ttsEmotion // ignore: cast_nullable_to_non_nullable
as String,ambientSfx: null == ambientSfx ? _self.ambientSfx : ambientSfx // ignore: cast_nullable_to_non_nullable
as String,subtitleText: null == subtitleText ? _self.subtitleText : subtitleText // ignore: cast_nullable_to_non_nullable
as String,keyframeUrl: freezed == keyframeUrl ? _self.keyframeUrl : keyframeUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$DiaryEntry {

 String get id;@JsonKey(name: 'character_id') String get characterId;@JsonKey(name: 'day_index') int get dayIndex;@JsonKey(name: 'entry_date') String get entryDate; String get title;@JsonKey(name: 'user_input') String get userInput; String get status; List<VlogShot> get shots;@JsonKey(name: 'proposed_diff') Map<String, dynamic> get proposedDiff;@JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds) List<String> get selectedOutfitIds;@JsonKey(name: 'storyboard_path') String? get storyboardPath;@JsonKey(name: 'video_url') String? get videoUrl;
/// Create a copy of DiaryEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DiaryEntryCopyWith<DiaryEntry> get copyWith => _$DiaryEntryCopyWithImpl<DiaryEntry>(this as DiaryEntry, _$identity);

  /// Serializes this DiaryEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DiaryEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DiaryEntry&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.characterId, _this.characterId) || other.characterId == _this.characterId)&&(identical(other.dayIndex, _this.dayIndex) || other.dayIndex == _this.dayIndex)&&(identical(other.entryDate, _this.entryDate) || other.entryDate == _this.entryDate)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.userInput, _this.userInput) || other.userInput == _this.userInput)&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.shots, _this.shots)&&const DeepCollectionEquality().equals(other.proposedDiff, _this.proposedDiff)&&const DeepCollectionEquality().equals(other.selectedOutfitIds, _this.selectedOutfitIds)&&(identical(other.storyboardPath, _this.storyboardPath) || other.storyboardPath == _this.storyboardPath)&&(identical(other.videoUrl, _this.videoUrl) || other.videoUrl == _this.videoUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DiaryEntry;
  return Object.hash(runtimeType,_this.id,_this.characterId,_this.dayIndex,_this.entryDate,_this.title,_this.userInput,_this.status,const DeepCollectionEquality().hash(_this.shots),const DeepCollectionEquality().hash(_this.proposedDiff),const DeepCollectionEquality().hash(_this.selectedOutfitIds),_this.storyboardPath,_this.videoUrl);
}

@override
String toString() {
  final _this = this as DiaryEntry;
  return 'DiaryEntry(id: ${_this.id}, characterId: ${_this.characterId}, dayIndex: ${_this.dayIndex}, entryDate: ${_this.entryDate}, title: ${_this.title}, userInput: ${_this.userInput}, status: ${_this.status}, shots: ${_this.shots}, proposedDiff: ${_this.proposedDiff}, selectedOutfitIds: ${_this.selectedOutfitIds}, storyboardPath: ${_this.storyboardPath}, videoUrl: ${_this.videoUrl})';
}


}

/// @nodoc
abstract mixin class $DiaryEntryCopyWith<$Res>  {
  factory $DiaryEntryCopyWith(DiaryEntry value, $Res Function(DiaryEntry) _then) = _$DiaryEntryCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'character_id') String characterId,@JsonKey(name: 'day_index') int dayIndex,@JsonKey(name: 'entry_date') String entryDate, String title,@JsonKey(name: 'user_input') String userInput, String status, List<VlogShot> shots,@JsonKey(name: 'proposed_diff') Map<String, dynamic> proposedDiff,@JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds) List<String> selectedOutfitIds,@JsonKey(name: 'storyboard_path') String? storyboardPath,@JsonKey(name: 'video_url') String? videoUrl
});




}
/// @nodoc
class _$DiaryEntryCopyWithImpl<$Res>
    implements $DiaryEntryCopyWith<$Res> {
  _$DiaryEntryCopyWithImpl(this._self, this._then);

  final DiaryEntry _self;
  final $Res Function(DiaryEntry) _then;

/// Create a copy of DiaryEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? characterId = null,Object? dayIndex = null,Object? entryDate = null,Object? title = null,Object? userInput = null,Object? status = null,Object? shots = null,Object? proposedDiff = null,Object? selectedOutfitIds = null,Object? storyboardPath = freezed,Object? videoUrl = freezed,}) {
  return _then(DiaryEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,characterId: null == characterId ? _self.characterId : characterId // ignore: cast_nullable_to_non_nullable
as String,dayIndex: null == dayIndex ? _self.dayIndex : dayIndex // ignore: cast_nullable_to_non_nullable
as int,entryDate: null == entryDate ? _self.entryDate : entryDate // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,userInput: null == userInput ? _self.userInput : userInput // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,shots: null == shots ? _self.shots : shots // ignore: cast_nullable_to_non_nullable
as List<VlogShot>,proposedDiff: null == proposedDiff ? _self.proposedDiff : proposedDiff // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,selectedOutfitIds: null == selectedOutfitIds ? _self.selectedOutfitIds : selectedOutfitIds // ignore: cast_nullable_to_non_nullable
as List<String>,storyboardPath: freezed == storyboardPath ? _self.storyboardPath : storyboardPath // ignore: cast_nullable_to_non_nullable
as String?,videoUrl: freezed == videoUrl ? _self.videoUrl : videoUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DiaryEntry].
extension DiaryEntryPatterns on DiaryEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DiaryEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DiaryEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DiaryEntry value)  $default,){
final _that = this;
switch (_that) {
case _DiaryEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DiaryEntry value)?  $default,){
final _that = this;
switch (_that) {
case _DiaryEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'day_index')  int dayIndex, @JsonKey(name: 'entry_date')  String entryDate,  String title, @JsonKey(name: 'user_input')  String userInput,  String status,  List<VlogShot> shots, @JsonKey(name: 'proposed_diff')  Map<String, dynamic> proposedDiff, @JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds)  List<String> selectedOutfitIds, @JsonKey(name: 'storyboard_path')  String? storyboardPath, @JsonKey(name: 'video_url')  String? videoUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DiaryEntry() when $default != null:
return $default(_that.id,_that.characterId,_that.dayIndex,_that.entryDate,_that.title,_that.userInput,_that.status,_that.shots,_that.proposedDiff,_that.selectedOutfitIds,_that.storyboardPath,_that.videoUrl);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'day_index')  int dayIndex, @JsonKey(name: 'entry_date')  String entryDate,  String title, @JsonKey(name: 'user_input')  String userInput,  String status,  List<VlogShot> shots, @JsonKey(name: 'proposed_diff')  Map<String, dynamic> proposedDiff, @JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds)  List<String> selectedOutfitIds, @JsonKey(name: 'storyboard_path')  String? storyboardPath, @JsonKey(name: 'video_url')  String? videoUrl)  $default,) {final _that = this;
switch (_that) {
case _DiaryEntry():
return $default(_that.id,_that.characterId,_that.dayIndex,_that.entryDate,_that.title,_that.userInput,_that.status,_that.shots,_that.proposedDiff,_that.selectedOutfitIds,_that.storyboardPath,_that.videoUrl);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'day_index')  int dayIndex, @JsonKey(name: 'entry_date')  String entryDate,  String title, @JsonKey(name: 'user_input')  String userInput,  String status,  List<VlogShot> shots, @JsonKey(name: 'proposed_diff')  Map<String, dynamic> proposedDiff, @JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds)  List<String> selectedOutfitIds, @JsonKey(name: 'storyboard_path')  String? storyboardPath, @JsonKey(name: 'video_url')  String? videoUrl)?  $default,) {final _that = this;
switch (_that) {
case _DiaryEntry() when $default != null:
return $default(_that.id,_that.characterId,_that.dayIndex,_that.entryDate,_that.title,_that.userInput,_that.status,_that.shots,_that.proposedDiff,_that.selectedOutfitIds,_that.storyboardPath,_that.videoUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DiaryEntry extends DiaryEntry {
  const _DiaryEntry({required this.id, @JsonKey(name: 'character_id') required this.characterId, @JsonKey(name: 'day_index') this.dayIndex = 1, @JsonKey(name: 'entry_date') this.entryDate = '', this.title = '', @JsonKey(name: 'user_input') this.userInput = '', this.status = 'draft',  List<VlogShot> shots = const [], @JsonKey(name: 'proposed_diff')  Map<String, dynamic> proposedDiff = const {}, @JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds)  List<String> selectedOutfitIds = const [], @JsonKey(name: 'storyboard_path') this.storyboardPath, @JsonKey(name: 'video_url') this.videoUrl}): _shots = shots,_proposedDiff = proposedDiff,_selectedOutfitIds = selectedOutfitIds,super._();
  factory _DiaryEntry.fromJson(Map<String, dynamic> json) => _$DiaryEntryFromJson(json);

@override final  String id;
@override@JsonKey(name: 'character_id') final  String characterId;
@override@JsonKey(name: 'day_index') final  int dayIndex;
@override@JsonKey(name: 'entry_date') final  String entryDate;
@override@JsonKey() final  String title;
@override@JsonKey(name: 'user_input') final  String userInput;
@override@JsonKey() final  String status;
 final  List<VlogShot> _shots;
@override@JsonKey() List<VlogShot> get shots {
  if (_shots is EqualUnmodifiableListView) return _shots;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_shots);
}

 final  Map<String, dynamic> _proposedDiff;
@override@JsonKey(name: 'proposed_diff') Map<String, dynamic> get proposedDiff {
  if (_proposedDiff is EqualUnmodifiableMapView) return _proposedDiff;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_proposedDiff);
}

 final  List<String> _selectedOutfitIds;
@override@JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds) List<String> get selectedOutfitIds {
  if (_selectedOutfitIds is EqualUnmodifiableListView) return _selectedOutfitIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_selectedOutfitIds);
}

@override@JsonKey(name: 'storyboard_path') final  String? storyboardPath;
@override@JsonKey(name: 'video_url') final  String? videoUrl;

/// Create a copy of DiaryEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DiaryEntryCopyWith<_DiaryEntry> get copyWith => __$DiaryEntryCopyWithImpl<_DiaryEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DiaryEntryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DiaryEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.characterId, characterId) || other.characterId == characterId)&&(identical(other.dayIndex, dayIndex) || other.dayIndex == dayIndex)&&(identical(other.entryDate, entryDate) || other.entryDate == entryDate)&&(identical(other.title, title) || other.title == title)&&(identical(other.userInput, userInput) || other.userInput == userInput)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.shots, _shots)&&const DeepCollectionEquality().equals(other.proposedDiff, _proposedDiff)&&const DeepCollectionEquality().equals(other.selectedOutfitIds, _selectedOutfitIds)&&(identical(other.storyboardPath, storyboardPath) || other.storyboardPath == storyboardPath)&&(identical(other.videoUrl, videoUrl) || other.videoUrl == videoUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,characterId,dayIndex,entryDate,title,userInput,status,const DeepCollectionEquality().hash(_shots),const DeepCollectionEquality().hash(_proposedDiff),const DeepCollectionEquality().hash(_selectedOutfitIds),storyboardPath,videoUrl);
}

@override
String toString() {
    return 'DiaryEntry(id: $id, characterId: $characterId, dayIndex: $dayIndex, entryDate: $entryDate, title: $title, userInput: $userInput, status: $status, shots: $shots, proposedDiff: $proposedDiff, selectedOutfitIds: $selectedOutfitIds, storyboardPath: $storyboardPath, videoUrl: $videoUrl)';
}


}

/// @nodoc
abstract mixin class _$DiaryEntryCopyWith<$Res> implements $DiaryEntryCopyWith<$Res> {
  factory _$DiaryEntryCopyWith(_DiaryEntry value, $Res Function(_DiaryEntry) _then) = __$DiaryEntryCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'character_id') String characterId,@JsonKey(name: 'day_index') int dayIndex,@JsonKey(name: 'entry_date') String entryDate, String title,@JsonKey(name: 'user_input') String userInput, String status, List<VlogShot> shots,@JsonKey(name: 'proposed_diff') Map<String, dynamic> proposedDiff,@JsonKey(name: 'selected_outfit_ids', fromJson: _stringIds) List<String> selectedOutfitIds,@JsonKey(name: 'storyboard_path') String? storyboardPath,@JsonKey(name: 'video_url') String? videoUrl
});




}
/// @nodoc
class __$DiaryEntryCopyWithImpl<$Res>
    implements _$DiaryEntryCopyWith<$Res> {
  __$DiaryEntryCopyWithImpl(this._self, this._then);

  final _DiaryEntry _self;
  final $Res Function(_DiaryEntry) _then;

/// Create a copy of DiaryEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? characterId = null,Object? dayIndex = null,Object? entryDate = null,Object? title = null,Object? userInput = null,Object? status = null,Object? shots = null,Object? proposedDiff = null,Object? selectedOutfitIds = null,Object? storyboardPath = freezed,Object? videoUrl = freezed,}) {
  return _then(_DiaryEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,characterId: null == characterId ? _self.characterId : characterId // ignore: cast_nullable_to_non_nullable
as String,dayIndex: null == dayIndex ? _self.dayIndex : dayIndex // ignore: cast_nullable_to_non_nullable
as int,entryDate: null == entryDate ? _self.entryDate : entryDate // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,userInput: null == userInput ? _self.userInput : userInput // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,shots: null == shots ? _self._shots : shots // ignore: cast_nullable_to_non_nullable
as List<VlogShot>,proposedDiff: null == proposedDiff ? _self._proposedDiff : proposedDiff // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,selectedOutfitIds: null == selectedOutfitIds ? _self._selectedOutfitIds : selectedOutfitIds // ignore: cast_nullable_to_non_nullable
as List<String>,storyboardPath: freezed == storyboardPath ? _self.storyboardPath : storyboardPath // ignore: cast_nullable_to_non_nullable
as String?,videoUrl: freezed == videoUrl ? _self.videoUrl : videoUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$RenderJob {

 String get id;@JsonKey(name: 'entry_id') String get entryId; String get backend; String get status; int get progress;@JsonKey(name: 'stage_message') String get stageMessage;@JsonKey(name: 'output_video_url') String? get outputVideoUrl;@JsonKey(name: 'error_message') String? get errorMessage;
/// Create a copy of RenderJob
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RenderJobCopyWith<RenderJob> get copyWith => _$RenderJobCopyWithImpl<RenderJob>(this as RenderJob, _$identity);

  /// Serializes this RenderJob to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RenderJob;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RenderJob&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.entryId, _this.entryId) || other.entryId == _this.entryId)&&(identical(other.backend, _this.backend) || other.backend == _this.backend)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.progress, _this.progress) || other.progress == _this.progress)&&(identical(other.stageMessage, _this.stageMessage) || other.stageMessage == _this.stageMessage)&&(identical(other.outputVideoUrl, _this.outputVideoUrl) || other.outputVideoUrl == _this.outputVideoUrl)&&(identical(other.errorMessage, _this.errorMessage) || other.errorMessage == _this.errorMessage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RenderJob;
  return Object.hash(runtimeType,_this.id,_this.entryId,_this.backend,_this.status,_this.progress,_this.stageMessage,_this.outputVideoUrl,_this.errorMessage);
}

@override
String toString() {
  final _this = this as RenderJob;
  return 'RenderJob(id: ${_this.id}, entryId: ${_this.entryId}, backend: ${_this.backend}, status: ${_this.status}, progress: ${_this.progress}, stageMessage: ${_this.stageMessage}, outputVideoUrl: ${_this.outputVideoUrl}, errorMessage: ${_this.errorMessage})';
}


}

/// @nodoc
abstract mixin class $RenderJobCopyWith<$Res>  {
  factory $RenderJobCopyWith(RenderJob value, $Res Function(RenderJob) _then) = _$RenderJobCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'entry_id') String entryId, String backend, String status, int progress,@JsonKey(name: 'stage_message') String stageMessage,@JsonKey(name: 'output_video_url') String? outputVideoUrl,@JsonKey(name: 'error_message') String? errorMessage
});




}
/// @nodoc
class _$RenderJobCopyWithImpl<$Res>
    implements $RenderJobCopyWith<$Res> {
  _$RenderJobCopyWithImpl(this._self, this._then);

  final RenderJob _self;
  final $Res Function(RenderJob) _then;

/// Create a copy of RenderJob
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? entryId = null,Object? backend = null,Object? status = null,Object? progress = null,Object? stageMessage = null,Object? outputVideoUrl = freezed,Object? errorMessage = freezed,}) {
  return _then(RenderJob(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entryId: null == entryId ? _self.entryId : entryId // ignore: cast_nullable_to_non_nullable
as String,backend: null == backend ? _self.backend : backend // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,progress: null == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as int,stageMessage: null == stageMessage ? _self.stageMessage : stageMessage // ignore: cast_nullable_to_non_nullable
as String,outputVideoUrl: freezed == outputVideoUrl ? _self.outputVideoUrl : outputVideoUrl // ignore: cast_nullable_to_non_nullable
as String?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [RenderJob].
extension RenderJobPatterns on RenderJob {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RenderJob value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RenderJob() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RenderJob value)  $default,){
final _that = this;
switch (_that) {
case _RenderJob():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RenderJob value)?  $default,){
final _that = this;
switch (_that) {
case _RenderJob() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'entry_id')  String entryId,  String backend,  String status,  int progress, @JsonKey(name: 'stage_message')  String stageMessage, @JsonKey(name: 'output_video_url')  String? outputVideoUrl, @JsonKey(name: 'error_message')  String? errorMessage)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RenderJob() when $default != null:
return $default(_that.id,_that.entryId,_that.backend,_that.status,_that.progress,_that.stageMessage,_that.outputVideoUrl,_that.errorMessage);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'entry_id')  String entryId,  String backend,  String status,  int progress, @JsonKey(name: 'stage_message')  String stageMessage, @JsonKey(name: 'output_video_url')  String? outputVideoUrl, @JsonKey(name: 'error_message')  String? errorMessage)  $default,) {final _that = this;
switch (_that) {
case _RenderJob():
return $default(_that.id,_that.entryId,_that.backend,_that.status,_that.progress,_that.stageMessage,_that.outputVideoUrl,_that.errorMessage);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'entry_id')  String entryId,  String backend,  String status,  int progress, @JsonKey(name: 'stage_message')  String stageMessage, @JsonKey(name: 'output_video_url')  String? outputVideoUrl, @JsonKey(name: 'error_message')  String? errorMessage)?  $default,) {final _that = this;
switch (_that) {
case _RenderJob() when $default != null:
return $default(_that.id,_that.entryId,_that.backend,_that.status,_that.progress,_that.stageMessage,_that.outputVideoUrl,_that.errorMessage);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RenderJob extends RenderJob {
  const _RenderJob({required this.id, @JsonKey(name: 'entry_id') required this.entryId, this.backend = 'mock', this.status = 'queued', this.progress = 0, @JsonKey(name: 'stage_message') this.stageMessage = '', @JsonKey(name: 'output_video_url') this.outputVideoUrl, @JsonKey(name: 'error_message') this.errorMessage}): super._();
  factory _RenderJob.fromJson(Map<String, dynamic> json) => _$RenderJobFromJson(json);

@override final  String id;
@override@JsonKey(name: 'entry_id') final  String entryId;
@override@JsonKey() final  String backend;
@override@JsonKey() final  String status;
@override@JsonKey() final  int progress;
@override@JsonKey(name: 'stage_message') final  String stageMessage;
@override@JsonKey(name: 'output_video_url') final  String? outputVideoUrl;
@override@JsonKey(name: 'error_message') final  String? errorMessage;

/// Create a copy of RenderJob
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RenderJobCopyWith<_RenderJob> get copyWith => __$RenderJobCopyWithImpl<_RenderJob>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RenderJobToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RenderJob&&(identical(other.id, id) || other.id == id)&&(identical(other.entryId, entryId) || other.entryId == entryId)&&(identical(other.backend, backend) || other.backend == backend)&&(identical(other.status, status) || other.status == status)&&(identical(other.progress, progress) || other.progress == progress)&&(identical(other.stageMessage, stageMessage) || other.stageMessage == stageMessage)&&(identical(other.outputVideoUrl, outputVideoUrl) || other.outputVideoUrl == outputVideoUrl)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,entryId,backend,status,progress,stageMessage,outputVideoUrl,errorMessage);
}

@override
String toString() {
    return 'RenderJob(id: $id, entryId: $entryId, backend: $backend, status: $status, progress: $progress, stageMessage: $stageMessage, outputVideoUrl: $outputVideoUrl, errorMessage: $errorMessage)';
}


}

/// @nodoc
abstract mixin class _$RenderJobCopyWith<$Res> implements $RenderJobCopyWith<$Res> {
  factory _$RenderJobCopyWith(_RenderJob value, $Res Function(_RenderJob) _then) = __$RenderJobCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'entry_id') String entryId, String backend, String status, int progress,@JsonKey(name: 'stage_message') String stageMessage,@JsonKey(name: 'output_video_url') String? outputVideoUrl,@JsonKey(name: 'error_message') String? errorMessage
});




}
/// @nodoc
class __$RenderJobCopyWithImpl<$Res>
    implements _$RenderJobCopyWith<$Res> {
  __$RenderJobCopyWithImpl(this._self, this._then);

  final _RenderJob _self;
  final $Res Function(_RenderJob) _then;

/// Create a copy of RenderJob
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? entryId = null,Object? backend = null,Object? status = null,Object? progress = null,Object? stageMessage = null,Object? outputVideoUrl = freezed,Object? errorMessage = freezed,}) {
  return _then(_RenderJob(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entryId: null == entryId ? _self.entryId : entryId // ignore: cast_nullable_to_non_nullable
as String,backend: null == backend ? _self.backend : backend // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,progress: null == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as int,stageMessage: null == stageMessage ? _self.stageMessage : stageMessage // ignore: cast_nullable_to_non_nullable
as String,outputVideoUrl: freezed == outputVideoUrl ? _self.outputVideoUrl : outputVideoUrl // ignore: cast_nullable_to_non_nullable
as String?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on

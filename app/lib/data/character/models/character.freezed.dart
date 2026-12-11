// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'character.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CharacterSummary {

 String get id; String get name; String get city;@JsonKey(name: 'avatar_url') String? get avatarUrl;@JsonKey(name: 'voice_id') String get voiceId;@JsonKey(name: 'diary_version') int get diaryVersion;@JsonKey(name: 'current_day_index') int get currentDayIndex;@JsonKey(name: 'current_date') String get currentDate; String get weather;@JsonKey(name: 'temperature_c') int get temperatureC;@JsonKey(name: 'pet_count') int get petCount;@JsonKey(name: 'wardrobe_count') int get wardrobeCount;@JsonKey(name: 'active_loop_count') int get activeLoopCount;
/// Create a copy of CharacterSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CharacterSummaryCopyWith<CharacterSummary> get copyWith => _$CharacterSummaryCopyWithImpl<CharacterSummary>(this as CharacterSummary, _$identity);

  /// Serializes this CharacterSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CharacterSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CharacterSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.avatarUrl, _this.avatarUrl) || other.avatarUrl == _this.avatarUrl)&&(identical(other.voiceId, _this.voiceId) || other.voiceId == _this.voiceId)&&(identical(other.diaryVersion, _this.diaryVersion) || other.diaryVersion == _this.diaryVersion)&&(identical(other.currentDayIndex, _this.currentDayIndex) || other.currentDayIndex == _this.currentDayIndex)&&(identical(other.currentDate, _this.currentDate) || other.currentDate == _this.currentDate)&&(identical(other.weather, _this.weather) || other.weather == _this.weather)&&(identical(other.temperatureC, _this.temperatureC) || other.temperatureC == _this.temperatureC)&&(identical(other.petCount, _this.petCount) || other.petCount == _this.petCount)&&(identical(other.wardrobeCount, _this.wardrobeCount) || other.wardrobeCount == _this.wardrobeCount)&&(identical(other.activeLoopCount, _this.activeLoopCount) || other.activeLoopCount == _this.activeLoopCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CharacterSummary;
  return Object.hash(runtimeType,_this.id,_this.name,_this.city,_this.avatarUrl,_this.voiceId,_this.diaryVersion,_this.currentDayIndex,_this.currentDate,_this.weather,_this.temperatureC,_this.petCount,_this.wardrobeCount,_this.activeLoopCount);
}

@override
String toString() {
  final _this = this as CharacterSummary;
  return 'CharacterSummary(id: ${_this.id}, name: ${_this.name}, city: ${_this.city}, avatarUrl: ${_this.avatarUrl}, voiceId: ${_this.voiceId}, diaryVersion: ${_this.diaryVersion}, currentDayIndex: ${_this.currentDayIndex}, currentDate: ${_this.currentDate}, weather: ${_this.weather}, temperatureC: ${_this.temperatureC}, petCount: ${_this.petCount}, wardrobeCount: ${_this.wardrobeCount}, activeLoopCount: ${_this.activeLoopCount})';
}


}

/// @nodoc
abstract mixin class $CharacterSummaryCopyWith<$Res>  {
  factory $CharacterSummaryCopyWith(CharacterSummary value, $Res Function(CharacterSummary) _then) = _$CharacterSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String city,@JsonKey(name: 'avatar_url') String? avatarUrl,@JsonKey(name: 'voice_id') String voiceId,@JsonKey(name: 'diary_version') int diaryVersion,@JsonKey(name: 'current_day_index') int currentDayIndex,@JsonKey(name: 'current_date') String currentDate, String weather,@JsonKey(name: 'temperature_c') int temperatureC,@JsonKey(name: 'pet_count') int petCount,@JsonKey(name: 'wardrobe_count') int wardrobeCount,@JsonKey(name: 'active_loop_count') int activeLoopCount
});




}
/// @nodoc
class _$CharacterSummaryCopyWithImpl<$Res>
    implements $CharacterSummaryCopyWith<$Res> {
  _$CharacterSummaryCopyWithImpl(this._self, this._then);

  final CharacterSummary _self;
  final $Res Function(CharacterSummary) _then;

/// Create a copy of CharacterSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? city = null,Object? avatarUrl = freezed,Object? voiceId = null,Object? diaryVersion = null,Object? currentDayIndex = null,Object? currentDate = null,Object? weather = null,Object? temperatureC = null,Object? petCount = null,Object? wardrobeCount = null,Object? activeLoopCount = null,}) {
  return _then(CharacterSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,voiceId: null == voiceId ? _self.voiceId : voiceId // ignore: cast_nullable_to_non_nullable
as String,diaryVersion: null == diaryVersion ? _self.diaryVersion : diaryVersion // ignore: cast_nullable_to_non_nullable
as int,currentDayIndex: null == currentDayIndex ? _self.currentDayIndex : currentDayIndex // ignore: cast_nullable_to_non_nullable
as int,currentDate: null == currentDate ? _self.currentDate : currentDate // ignore: cast_nullable_to_non_nullable
as String,weather: null == weather ? _self.weather : weather // ignore: cast_nullable_to_non_nullable
as String,temperatureC: null == temperatureC ? _self.temperatureC : temperatureC // ignore: cast_nullable_to_non_nullable
as int,petCount: null == petCount ? _self.petCount : petCount // ignore: cast_nullable_to_non_nullable
as int,wardrobeCount: null == wardrobeCount ? _self.wardrobeCount : wardrobeCount // ignore: cast_nullable_to_non_nullable
as int,activeLoopCount: null == activeLoopCount ? _self.activeLoopCount : activeLoopCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CharacterSummary].
extension CharacterSummaryPatterns on CharacterSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CharacterSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CharacterSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CharacterSummary value)  $default,){
final _that = this;
switch (_that) {
case _CharacterSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CharacterSummary value)?  $default,){
final _that = this;
switch (_that) {
case _CharacterSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String city, @JsonKey(name: 'avatar_url')  String? avatarUrl, @JsonKey(name: 'voice_id')  String voiceId, @JsonKey(name: 'diary_version')  int diaryVersion, @JsonKey(name: 'current_day_index')  int currentDayIndex, @JsonKey(name: 'current_date')  String currentDate,  String weather, @JsonKey(name: 'temperature_c')  int temperatureC, @JsonKey(name: 'pet_count')  int petCount, @JsonKey(name: 'wardrobe_count')  int wardrobeCount, @JsonKey(name: 'active_loop_count')  int activeLoopCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CharacterSummary() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.avatarUrl,_that.voiceId,_that.diaryVersion,_that.currentDayIndex,_that.currentDate,_that.weather,_that.temperatureC,_that.petCount,_that.wardrobeCount,_that.activeLoopCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String city, @JsonKey(name: 'avatar_url')  String? avatarUrl, @JsonKey(name: 'voice_id')  String voiceId, @JsonKey(name: 'diary_version')  int diaryVersion, @JsonKey(name: 'current_day_index')  int currentDayIndex, @JsonKey(name: 'current_date')  String currentDate,  String weather, @JsonKey(name: 'temperature_c')  int temperatureC, @JsonKey(name: 'pet_count')  int petCount, @JsonKey(name: 'wardrobe_count')  int wardrobeCount, @JsonKey(name: 'active_loop_count')  int activeLoopCount)  $default,) {final _that = this;
switch (_that) {
case _CharacterSummary():
return $default(_that.id,_that.name,_that.city,_that.avatarUrl,_that.voiceId,_that.diaryVersion,_that.currentDayIndex,_that.currentDate,_that.weather,_that.temperatureC,_that.petCount,_that.wardrobeCount,_that.activeLoopCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String city, @JsonKey(name: 'avatar_url')  String? avatarUrl, @JsonKey(name: 'voice_id')  String voiceId, @JsonKey(name: 'diary_version')  int diaryVersion, @JsonKey(name: 'current_day_index')  int currentDayIndex, @JsonKey(name: 'current_date')  String currentDate,  String weather, @JsonKey(name: 'temperature_c')  int temperatureC, @JsonKey(name: 'pet_count')  int petCount, @JsonKey(name: 'wardrobe_count')  int wardrobeCount, @JsonKey(name: 'active_loop_count')  int activeLoopCount)?  $default,) {final _that = this;
switch (_that) {
case _CharacterSummary() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.avatarUrl,_that.voiceId,_that.diaryVersion,_that.currentDayIndex,_that.currentDate,_that.weather,_that.temperatureC,_that.petCount,_that.wardrobeCount,_that.activeLoopCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CharacterSummary extends CharacterSummary {
  const _CharacterSummary({required this.id, required this.name, required this.city, @JsonKey(name: 'avatar_url') this.avatarUrl, @JsonKey(name: 'voice_id') this.voiceId = 'Vivian', @JsonKey(name: 'diary_version') this.diaryVersion = 1, @JsonKey(name: 'current_day_index') this.currentDayIndex = 1, @JsonKey(name: 'current_date') this.currentDate = '', this.weather = '', @JsonKey(name: 'temperature_c') this.temperatureC = 20, @JsonKey(name: 'pet_count') this.petCount = 0, @JsonKey(name: 'wardrobe_count') this.wardrobeCount = 0, @JsonKey(name: 'active_loop_count') this.activeLoopCount = 0}): super._();
  factory _CharacterSummary.fromJson(Map<String, dynamic> json) => _$CharacterSummaryFromJson(json);

@override final  String id;
@override final  String name;
@override final  String city;
@override@JsonKey(name: 'avatar_url') final  String? avatarUrl;
@override@JsonKey(name: 'voice_id') final  String voiceId;
@override@JsonKey(name: 'diary_version') final  int diaryVersion;
@override@JsonKey(name: 'current_day_index') final  int currentDayIndex;
@override@JsonKey(name: 'current_date') final  String currentDate;
@override@JsonKey() final  String weather;
@override@JsonKey(name: 'temperature_c') final  int temperatureC;
@override@JsonKey(name: 'pet_count') final  int petCount;
@override@JsonKey(name: 'wardrobe_count') final  int wardrobeCount;
@override@JsonKey(name: 'active_loop_count') final  int activeLoopCount;

/// Create a copy of CharacterSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CharacterSummaryCopyWith<_CharacterSummary> get copyWith => __$CharacterSummaryCopyWithImpl<_CharacterSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CharacterSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CharacterSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.city, city) || other.city == city)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.voiceId, voiceId) || other.voiceId == voiceId)&&(identical(other.diaryVersion, diaryVersion) || other.diaryVersion == diaryVersion)&&(identical(other.currentDayIndex, currentDayIndex) || other.currentDayIndex == currentDayIndex)&&(identical(other.currentDate, currentDate) || other.currentDate == currentDate)&&(identical(other.weather, weather) || other.weather == weather)&&(identical(other.temperatureC, temperatureC) || other.temperatureC == temperatureC)&&(identical(other.petCount, petCount) || other.petCount == petCount)&&(identical(other.wardrobeCount, wardrobeCount) || other.wardrobeCount == wardrobeCount)&&(identical(other.activeLoopCount, activeLoopCount) || other.activeLoopCount == activeLoopCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,city,avatarUrl,voiceId,diaryVersion,currentDayIndex,currentDate,weather,temperatureC,petCount,wardrobeCount,activeLoopCount);
}

@override
String toString() {
    return 'CharacterSummary(id: $id, name: $name, city: $city, avatarUrl: $avatarUrl, voiceId: $voiceId, diaryVersion: $diaryVersion, currentDayIndex: $currentDayIndex, currentDate: $currentDate, weather: $weather, temperatureC: $temperatureC, petCount: $petCount, wardrobeCount: $wardrobeCount, activeLoopCount: $activeLoopCount)';
}


}

/// @nodoc
abstract mixin class _$CharacterSummaryCopyWith<$Res> implements $CharacterSummaryCopyWith<$Res> {
  factory _$CharacterSummaryCopyWith(_CharacterSummary value, $Res Function(_CharacterSummary) _then) = __$CharacterSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String city,@JsonKey(name: 'avatar_url') String? avatarUrl,@JsonKey(name: 'voice_id') String voiceId,@JsonKey(name: 'diary_version') int diaryVersion,@JsonKey(name: 'current_day_index') int currentDayIndex,@JsonKey(name: 'current_date') String currentDate, String weather,@JsonKey(name: 'temperature_c') int temperatureC,@JsonKey(name: 'pet_count') int petCount,@JsonKey(name: 'wardrobe_count') int wardrobeCount,@JsonKey(name: 'active_loop_count') int activeLoopCount
});




}
/// @nodoc
class __$CharacterSummaryCopyWithImpl<$Res>
    implements _$CharacterSummaryCopyWith<$Res> {
  __$CharacterSummaryCopyWithImpl(this._self, this._then);

  final _CharacterSummary _self;
  final $Res Function(_CharacterSummary) _then;

/// Create a copy of CharacterSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? city = null,Object? avatarUrl = freezed,Object? voiceId = null,Object? diaryVersion = null,Object? currentDayIndex = null,Object? currentDate = null,Object? weather = null,Object? temperatureC = null,Object? petCount = null,Object? wardrobeCount = null,Object? activeLoopCount = null,}) {
  return _then(_CharacterSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,voiceId: null == voiceId ? _self.voiceId : voiceId // ignore: cast_nullable_to_non_nullable
as String,diaryVersion: null == diaryVersion ? _self.diaryVersion : diaryVersion // ignore: cast_nullable_to_non_nullable
as int,currentDayIndex: null == currentDayIndex ? _self.currentDayIndex : currentDayIndex // ignore: cast_nullable_to_non_nullable
as int,currentDate: null == currentDate ? _self.currentDate : currentDate // ignore: cast_nullable_to_non_nullable
as String,weather: null == weather ? _self.weather : weather // ignore: cast_nullable_to_non_nullable
as String,temperatureC: null == temperatureC ? _self.temperatureC : temperatureC // ignore: cast_nullable_to_non_nullable
as int,petCount: null == petCount ? _self.petCount : petCount // ignore: cast_nullable_to_non_nullable
as int,wardrobeCount: null == wardrobeCount ? _self.wardrobeCount : wardrobeCount // ignore: cast_nullable_to_non_nullable
as int,activeLoopCount: null == activeLoopCount ? _self.activeLoopCount : activeLoopCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$PetInfo {

@JsonKey(name: 'pet_id') String get petId; String get name; String get species;@JsonKey(name: 'recent_status') String get recentStatus;
/// Create a copy of PetInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PetInfoCopyWith<PetInfo> get copyWith => _$PetInfoCopyWithImpl<PetInfo>(this as PetInfo, _$identity);

  /// Serializes this PetInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PetInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PetInfo&&(identical(other.petId, _this.petId) || other.petId == _this.petId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.species, _this.species) || other.species == _this.species)&&(identical(other.recentStatus, _this.recentStatus) || other.recentStatus == _this.recentStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PetInfo;
  return Object.hash(runtimeType,_this.petId,_this.name,_this.species,_this.recentStatus);
}

@override
String toString() {
  final _this = this as PetInfo;
  return 'PetInfo(petId: ${_this.petId}, name: ${_this.name}, species: ${_this.species}, recentStatus: ${_this.recentStatus})';
}


}

/// @nodoc
abstract mixin class $PetInfoCopyWith<$Res>  {
  factory $PetInfoCopyWith(PetInfo value, $Res Function(PetInfo) _then) = _$PetInfoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'pet_id') String petId, String name, String species,@JsonKey(name: 'recent_status') String recentStatus
});




}
/// @nodoc
class _$PetInfoCopyWithImpl<$Res>
    implements $PetInfoCopyWith<$Res> {
  _$PetInfoCopyWithImpl(this._self, this._then);

  final PetInfo _self;
  final $Res Function(PetInfo) _then;

/// Create a copy of PetInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? petId = null,Object? name = null,Object? species = null,Object? recentStatus = null,}) {
  return _then(PetInfo(
petId: null == petId ? _self.petId : petId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,species: null == species ? _self.species : species // ignore: cast_nullable_to_non_nullable
as String,recentStatus: null == recentStatus ? _self.recentStatus : recentStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PetInfo].
extension PetInfoPatterns on PetInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PetInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PetInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PetInfo value)  $default,){
final _that = this;
switch (_that) {
case _PetInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PetInfo value)?  $default,){
final _that = this;
switch (_that) {
case _PetInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'pet_id')  String petId,  String name,  String species, @JsonKey(name: 'recent_status')  String recentStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PetInfo() when $default != null:
return $default(_that.petId,_that.name,_that.species,_that.recentStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'pet_id')  String petId,  String name,  String species, @JsonKey(name: 'recent_status')  String recentStatus)  $default,) {final _that = this;
switch (_that) {
case _PetInfo():
return $default(_that.petId,_that.name,_that.species,_that.recentStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'pet_id')  String petId,  String name,  String species, @JsonKey(name: 'recent_status')  String recentStatus)?  $default,) {final _that = this;
switch (_that) {
case _PetInfo() when $default != null:
return $default(_that.petId,_that.name,_that.species,_that.recentStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PetInfo extends PetInfo {
  const _PetInfo({@JsonKey(name: 'pet_id') this.petId = '', this.name = '', this.species = '', @JsonKey(name: 'recent_status') this.recentStatus = ''}): super._();
  factory _PetInfo.fromJson(Map<String, dynamic> json) => _$PetInfoFromJson(json);

@override@JsonKey(name: 'pet_id') final  String petId;
@override@JsonKey() final  String name;
@override@JsonKey() final  String species;
@override@JsonKey(name: 'recent_status') final  String recentStatus;

/// Create a copy of PetInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PetInfoCopyWith<_PetInfo> get copyWith => __$PetInfoCopyWithImpl<_PetInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PetInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PetInfo&&(identical(other.petId, petId) || other.petId == petId)&&(identical(other.name, name) || other.name == name)&&(identical(other.species, species) || other.species == species)&&(identical(other.recentStatus, recentStatus) || other.recentStatus == recentStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,petId,name,species,recentStatus);
}

@override
String toString() {
    return 'PetInfo(petId: $petId, name: $name, species: $species, recentStatus: $recentStatus)';
}


}

/// @nodoc
abstract mixin class _$PetInfoCopyWith<$Res> implements $PetInfoCopyWith<$Res> {
  factory _$PetInfoCopyWith(_PetInfo value, $Res Function(_PetInfo) _then) = __$PetInfoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'pet_id') String petId, String name, String species,@JsonKey(name: 'recent_status') String recentStatus
});




}
/// @nodoc
class __$PetInfoCopyWithImpl<$Res>
    implements _$PetInfoCopyWith<$Res> {
  __$PetInfoCopyWithImpl(this._self, this._then);

  final _PetInfo _self;
  final $Res Function(_PetInfo) _then;

/// Create a copy of PetInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? petId = null,Object? name = null,Object? species = null,Object? recentStatus = null,}) {
  return _then(_PetInfo(
petId: null == petId ? _self.petId : petId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,species: null == species ? _self.species : species // ignore: cast_nullable_to_non_nullable
as String,recentStatus: null == recentStatus ? _self.recentStatus : recentStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$WardrobeItem {

@JsonKey(name: 'item_id') String get itemId; String get category; String get name;@JsonKey(name: 'visual_prompt_tag') String get visualPromptTag;@JsonKey(name: 'ref_image_uri') String get refImageUri;@JsonKey(name: 'wear_count') int get wearCount;@JsonKey(name: 'last_worn_day') int? get lastWornDay;@JsonKey(name: 'origin_note') String get originNote;
/// Create a copy of WardrobeItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WardrobeItemCopyWith<WardrobeItem> get copyWith => _$WardrobeItemCopyWithImpl<WardrobeItem>(this as WardrobeItem, _$identity);

  /// Serializes this WardrobeItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WardrobeItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WardrobeItem&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.visualPromptTag, _this.visualPromptTag) || other.visualPromptTag == _this.visualPromptTag)&&(identical(other.refImageUri, _this.refImageUri) || other.refImageUri == _this.refImageUri)&&(identical(other.wearCount, _this.wearCount) || other.wearCount == _this.wearCount)&&(identical(other.lastWornDay, _this.lastWornDay) || other.lastWornDay == _this.lastWornDay)&&(identical(other.originNote, _this.originNote) || other.originNote == _this.originNote));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WardrobeItem;
  return Object.hash(runtimeType,_this.itemId,_this.category,_this.name,_this.visualPromptTag,_this.refImageUri,_this.wearCount,_this.lastWornDay,_this.originNote);
}

@override
String toString() {
  final _this = this as WardrobeItem;
  return 'WardrobeItem(itemId: ${_this.itemId}, category: ${_this.category}, name: ${_this.name}, visualPromptTag: ${_this.visualPromptTag}, refImageUri: ${_this.refImageUri}, wearCount: ${_this.wearCount}, lastWornDay: ${_this.lastWornDay}, originNote: ${_this.originNote})';
}


}

/// @nodoc
abstract mixin class $WardrobeItemCopyWith<$Res>  {
  factory $WardrobeItemCopyWith(WardrobeItem value, $Res Function(WardrobeItem) _then) = _$WardrobeItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'item_id') String itemId, String category, String name,@JsonKey(name: 'visual_prompt_tag') String visualPromptTag,@JsonKey(name: 'ref_image_uri') String refImageUri,@JsonKey(name: 'wear_count') int wearCount,@JsonKey(name: 'last_worn_day') int? lastWornDay,@JsonKey(name: 'origin_note') String originNote
});




}
/// @nodoc
class _$WardrobeItemCopyWithImpl<$Res>
    implements $WardrobeItemCopyWith<$Res> {
  _$WardrobeItemCopyWithImpl(this._self, this._then);

  final WardrobeItem _self;
  final $Res Function(WardrobeItem) _then;

/// Create a copy of WardrobeItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? itemId = null,Object? category = null,Object? name = null,Object? visualPromptTag = null,Object? refImageUri = null,Object? wearCount = null,Object? lastWornDay = freezed,Object? originNote = null,}) {
  return _then(WardrobeItem(
itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,visualPromptTag: null == visualPromptTag ? _self.visualPromptTag : visualPromptTag // ignore: cast_nullable_to_non_nullable
as String,refImageUri: null == refImageUri ? _self.refImageUri : refImageUri // ignore: cast_nullable_to_non_nullable
as String,wearCount: null == wearCount ? _self.wearCount : wearCount // ignore: cast_nullable_to_non_nullable
as int,lastWornDay: freezed == lastWornDay ? _self.lastWornDay : lastWornDay // ignore: cast_nullable_to_non_nullable
as int?,originNote: null == originNote ? _self.originNote : originNote // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [WardrobeItem].
extension WardrobeItemPatterns on WardrobeItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WardrobeItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WardrobeItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WardrobeItem value)  $default,){
final _that = this;
switch (_that) {
case _WardrobeItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WardrobeItem value)?  $default,){
final _that = this;
switch (_that) {
case _WardrobeItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'item_id')  String itemId,  String category,  String name, @JsonKey(name: 'visual_prompt_tag')  String visualPromptTag, @JsonKey(name: 'ref_image_uri')  String refImageUri, @JsonKey(name: 'wear_count')  int wearCount, @JsonKey(name: 'last_worn_day')  int? lastWornDay, @JsonKey(name: 'origin_note')  String originNote)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WardrobeItem() when $default != null:
return $default(_that.itemId,_that.category,_that.name,_that.visualPromptTag,_that.refImageUri,_that.wearCount,_that.lastWornDay,_that.originNote);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'item_id')  String itemId,  String category,  String name, @JsonKey(name: 'visual_prompt_tag')  String visualPromptTag, @JsonKey(name: 'ref_image_uri')  String refImageUri, @JsonKey(name: 'wear_count')  int wearCount, @JsonKey(name: 'last_worn_day')  int? lastWornDay, @JsonKey(name: 'origin_note')  String originNote)  $default,) {final _that = this;
switch (_that) {
case _WardrobeItem():
return $default(_that.itemId,_that.category,_that.name,_that.visualPromptTag,_that.refImageUri,_that.wearCount,_that.lastWornDay,_that.originNote);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'item_id')  String itemId,  String category,  String name, @JsonKey(name: 'visual_prompt_tag')  String visualPromptTag, @JsonKey(name: 'ref_image_uri')  String refImageUri, @JsonKey(name: 'wear_count')  int wearCount, @JsonKey(name: 'last_worn_day')  int? lastWornDay, @JsonKey(name: 'origin_note')  String originNote)?  $default,) {final _that = this;
switch (_that) {
case _WardrobeItem() when $default != null:
return $default(_that.itemId,_that.category,_that.name,_that.visualPromptTag,_that.refImageUri,_that.wearCount,_that.lastWornDay,_that.originNote);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WardrobeItem extends WardrobeItem {
  const _WardrobeItem({@JsonKey(name: 'item_id') this.itemId = '', this.category = 'top', this.name = '', @JsonKey(name: 'visual_prompt_tag') this.visualPromptTag = '', @JsonKey(name: 'ref_image_uri') this.refImageUri = '', @JsonKey(name: 'wear_count') this.wearCount = 0, @JsonKey(name: 'last_worn_day') this.lastWornDay, @JsonKey(name: 'origin_note') this.originNote = ''}): super._();
  factory _WardrobeItem.fromJson(Map<String, dynamic> json) => _$WardrobeItemFromJson(json);

@override@JsonKey(name: 'item_id') final  String itemId;
@override@JsonKey() final  String category;
@override@JsonKey() final  String name;
@override@JsonKey(name: 'visual_prompt_tag') final  String visualPromptTag;
@override@JsonKey(name: 'ref_image_uri') final  String refImageUri;
@override@JsonKey(name: 'wear_count') final  int wearCount;
@override@JsonKey(name: 'last_worn_day') final  int? lastWornDay;
@override@JsonKey(name: 'origin_note') final  String originNote;

/// Create a copy of WardrobeItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WardrobeItemCopyWith<_WardrobeItem> get copyWith => __$WardrobeItemCopyWithImpl<_WardrobeItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WardrobeItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WardrobeItem&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.category, category) || other.category == category)&&(identical(other.name, name) || other.name == name)&&(identical(other.visualPromptTag, visualPromptTag) || other.visualPromptTag == visualPromptTag)&&(identical(other.refImageUri, refImageUri) || other.refImageUri == refImageUri)&&(identical(other.wearCount, wearCount) || other.wearCount == wearCount)&&(identical(other.lastWornDay, lastWornDay) || other.lastWornDay == lastWornDay)&&(identical(other.originNote, originNote) || other.originNote == originNote));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,itemId,category,name,visualPromptTag,refImageUri,wearCount,lastWornDay,originNote);
}

@override
String toString() {
    return 'WardrobeItem(itemId: $itemId, category: $category, name: $name, visualPromptTag: $visualPromptTag, refImageUri: $refImageUri, wearCount: $wearCount, lastWornDay: $lastWornDay, originNote: $originNote)';
}


}

/// @nodoc
abstract mixin class _$WardrobeItemCopyWith<$Res> implements $WardrobeItemCopyWith<$Res> {
  factory _$WardrobeItemCopyWith(_WardrobeItem value, $Res Function(_WardrobeItem) _then) = __$WardrobeItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'item_id') String itemId, String category, String name,@JsonKey(name: 'visual_prompt_tag') String visualPromptTag,@JsonKey(name: 'ref_image_uri') String refImageUri,@JsonKey(name: 'wear_count') int wearCount,@JsonKey(name: 'last_worn_day') int? lastWornDay,@JsonKey(name: 'origin_note') String originNote
});




}
/// @nodoc
class __$WardrobeItemCopyWithImpl<$Res>
    implements _$WardrobeItemCopyWith<$Res> {
  __$WardrobeItemCopyWithImpl(this._self, this._then);

  final _WardrobeItem _self;
  final $Res Function(_WardrobeItem) _then;

/// Create a copy of WardrobeItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? itemId = null,Object? category = null,Object? name = null,Object? visualPromptTag = null,Object? refImageUri = null,Object? wearCount = null,Object? lastWornDay = freezed,Object? originNote = null,}) {
  return _then(_WardrobeItem(
itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,visualPromptTag: null == visualPromptTag ? _self.visualPromptTag : visualPromptTag // ignore: cast_nullable_to_non_nullable
as String,refImageUri: null == refImageUri ? _self.refImageUri : refImageUri // ignore: cast_nullable_to_non_nullable
as String,wearCount: null == wearCount ? _self.wearCount : wearCount // ignore: cast_nullable_to_non_nullable
as int,lastWornDay: freezed == lastWornDay ? _self.lastWornDay : lastWornDay // ignore: cast_nullable_to_non_nullable
as int?,originNote: null == originNote ? _self.originNote : originNote // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$OpenLoopItem {

@JsonKey(name: 'loop_id') String get loopId; String get title; String get status;@JsonKey(name: 'created_day') int get createdDay;@JsonKey(name: 'due_day_hint') int? get dueDayHint; String get context;
/// Create a copy of OpenLoopItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenLoopItemCopyWith<OpenLoopItem> get copyWith => _$OpenLoopItemCopyWithImpl<OpenLoopItem>(this as OpenLoopItem, _$identity);

  /// Serializes this OpenLoopItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OpenLoopItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenLoopItem&&(identical(other.loopId, _this.loopId) || other.loopId == _this.loopId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdDay, _this.createdDay) || other.createdDay == _this.createdDay)&&(identical(other.dueDayHint, _this.dueDayHint) || other.dueDayHint == _this.dueDayHint)&&(identical(other.context, _this.context) || other.context == _this.context));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenLoopItem;
  return Object.hash(runtimeType,_this.loopId,_this.title,_this.status,_this.createdDay,_this.dueDayHint,_this.context);
}

@override
String toString() {
  final _this = this as OpenLoopItem;
  return 'OpenLoopItem(loopId: ${_this.loopId}, title: ${_this.title}, status: ${_this.status}, createdDay: ${_this.createdDay}, dueDayHint: ${_this.dueDayHint}, context: ${_this.context})';
}


}

/// @nodoc
abstract mixin class $OpenLoopItemCopyWith<$Res>  {
  factory $OpenLoopItemCopyWith(OpenLoopItem value, $Res Function(OpenLoopItem) _then) = _$OpenLoopItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'loop_id') String loopId, String title, String status,@JsonKey(name: 'created_day') int createdDay,@JsonKey(name: 'due_day_hint') int? dueDayHint, String context
});




}
/// @nodoc
class _$OpenLoopItemCopyWithImpl<$Res>
    implements $OpenLoopItemCopyWith<$Res> {
  _$OpenLoopItemCopyWithImpl(this._self, this._then);

  final OpenLoopItem _self;
  final $Res Function(OpenLoopItem) _then;

/// Create a copy of OpenLoopItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? loopId = null,Object? title = null,Object? status = null,Object? createdDay = null,Object? dueDayHint = freezed,Object? context = null,}) {
  return _then(OpenLoopItem(
loopId: null == loopId ? _self.loopId : loopId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdDay: null == createdDay ? _self.createdDay : createdDay // ignore: cast_nullable_to_non_nullable
as int,dueDayHint: freezed == dueDayHint ? _self.dueDayHint : dueDayHint // ignore: cast_nullable_to_non_nullable
as int?,context: null == context ? _self.context : context // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenLoopItem].
extension OpenLoopItemPatterns on OpenLoopItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenLoopItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenLoopItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenLoopItem value)  $default,){
final _that = this;
switch (_that) {
case _OpenLoopItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenLoopItem value)?  $default,){
final _that = this;
switch (_that) {
case _OpenLoopItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'loop_id')  String loopId,  String title,  String status, @JsonKey(name: 'created_day')  int createdDay, @JsonKey(name: 'due_day_hint')  int? dueDayHint,  String context)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenLoopItem() when $default != null:
return $default(_that.loopId,_that.title,_that.status,_that.createdDay,_that.dueDayHint,_that.context);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'loop_id')  String loopId,  String title,  String status, @JsonKey(name: 'created_day')  int createdDay, @JsonKey(name: 'due_day_hint')  int? dueDayHint,  String context)  $default,) {final _that = this;
switch (_that) {
case _OpenLoopItem():
return $default(_that.loopId,_that.title,_that.status,_that.createdDay,_that.dueDayHint,_that.context);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'loop_id')  String loopId,  String title,  String status, @JsonKey(name: 'created_day')  int createdDay, @JsonKey(name: 'due_day_hint')  int? dueDayHint,  String context)?  $default,) {final _that = this;
switch (_that) {
case _OpenLoopItem() when $default != null:
return $default(_that.loopId,_that.title,_that.status,_that.createdDay,_that.dueDayHint,_that.context);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OpenLoopItem extends OpenLoopItem {
  const _OpenLoopItem({@JsonKey(name: 'loop_id') this.loopId = '', this.title = '', this.status = 'active', @JsonKey(name: 'created_day') this.createdDay = 1, @JsonKey(name: 'due_day_hint') this.dueDayHint, this.context = ''}): super._();
  factory _OpenLoopItem.fromJson(Map<String, dynamic> json) => _$OpenLoopItemFromJson(json);

@override@JsonKey(name: 'loop_id') final  String loopId;
@override@JsonKey() final  String title;
@override@JsonKey() final  String status;
@override@JsonKey(name: 'created_day') final  int createdDay;
@override@JsonKey(name: 'due_day_hint') final  int? dueDayHint;
@override@JsonKey() final  String context;

/// Create a copy of OpenLoopItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenLoopItemCopyWith<_OpenLoopItem> get copyWith => __$OpenLoopItemCopyWithImpl<_OpenLoopItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OpenLoopItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenLoopItem&&(identical(other.loopId, loopId) || other.loopId == loopId)&&(identical(other.title, title) || other.title == title)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdDay, createdDay) || other.createdDay == createdDay)&&(identical(other.dueDayHint, dueDayHint) || other.dueDayHint == dueDayHint)&&(identical(other.context, context) || other.context == context));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,loopId,title,status,createdDay,dueDayHint,context);
}

@override
String toString() {
    return 'OpenLoopItem(loopId: $loopId, title: $title, status: $status, createdDay: $createdDay, dueDayHint: $dueDayHint, context: $context)';
}


}

/// @nodoc
abstract mixin class _$OpenLoopItemCopyWith<$Res> implements $OpenLoopItemCopyWith<$Res> {
  factory _$OpenLoopItemCopyWith(_OpenLoopItem value, $Res Function(_OpenLoopItem) _then) = __$OpenLoopItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'loop_id') String loopId, String title, String status,@JsonKey(name: 'created_day') int createdDay,@JsonKey(name: 'due_day_hint') int? dueDayHint, String context
});




}
/// @nodoc
class __$OpenLoopItemCopyWithImpl<$Res>
    implements _$OpenLoopItemCopyWith<$Res> {
  __$OpenLoopItemCopyWithImpl(this._self, this._then);

  final _OpenLoopItem _self;
  final $Res Function(_OpenLoopItem) _then;

/// Create a copy of OpenLoopItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? loopId = null,Object? title = null,Object? status = null,Object? createdDay = null,Object? dueDayHint = freezed,Object? context = null,}) {
  return _then(_OpenLoopItem(
loopId: null == loopId ? _self.loopId : loopId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdDay: null == createdDay ? _self.createdDay : createdDay // ignore: cast_nullable_to_non_nullable
as int,dueDayHint: freezed == dueDayHint ? _self.dueDayHint : dueDayHint // ignore: cast_nullable_to_non_nullable
as int?,context: null == context ? _self.context : context // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CharacterDetail {

 String get id; String get name; String get city;@JsonKey(name: 'avatar_url') String? get avatarUrl;@JsonKey(name: 'voice_id') String get voiceId;@JsonKey(name: 'diary_version') int get diaryVersion;@JsonKey(name: 'continuity_state') Map<String, dynamic> get continuityState;
/// Create a copy of CharacterDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CharacterDetailCopyWith<CharacterDetail> get copyWith => _$CharacterDetailCopyWithImpl<CharacterDetail>(this as CharacterDetail, _$identity);

  /// Serializes this CharacterDetail to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CharacterDetail;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CharacterDetail&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.avatarUrl, _this.avatarUrl) || other.avatarUrl == _this.avatarUrl)&&(identical(other.voiceId, _this.voiceId) || other.voiceId == _this.voiceId)&&(identical(other.diaryVersion, _this.diaryVersion) || other.diaryVersion == _this.diaryVersion)&&const DeepCollectionEquality().equals(other.continuityState, _this.continuityState));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CharacterDetail;
  return Object.hash(runtimeType,_this.id,_this.name,_this.city,_this.avatarUrl,_this.voiceId,_this.diaryVersion,const DeepCollectionEquality().hash(_this.continuityState));
}

@override
String toString() {
  final _this = this as CharacterDetail;
  return 'CharacterDetail(id: ${_this.id}, name: ${_this.name}, city: ${_this.city}, avatarUrl: ${_this.avatarUrl}, voiceId: ${_this.voiceId}, diaryVersion: ${_this.diaryVersion}, continuityState: ${_this.continuityState})';
}


}

/// @nodoc
abstract mixin class $CharacterDetailCopyWith<$Res>  {
  factory $CharacterDetailCopyWith(CharacterDetail value, $Res Function(CharacterDetail) _then) = _$CharacterDetailCopyWithImpl;
@useResult
$Res call({
 String id, String name, String city,@JsonKey(name: 'avatar_url') String? avatarUrl,@JsonKey(name: 'voice_id') String voiceId,@JsonKey(name: 'diary_version') int diaryVersion,@JsonKey(name: 'continuity_state') Map<String, dynamic> continuityState
});




}
/// @nodoc
class _$CharacterDetailCopyWithImpl<$Res>
    implements $CharacterDetailCopyWith<$Res> {
  _$CharacterDetailCopyWithImpl(this._self, this._then);

  final CharacterDetail _self;
  final $Res Function(CharacterDetail) _then;

/// Create a copy of CharacterDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? city = null,Object? avatarUrl = freezed,Object? voiceId = null,Object? diaryVersion = null,Object? continuityState = null,}) {
  return _then(CharacterDetail(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,voiceId: null == voiceId ? _self.voiceId : voiceId // ignore: cast_nullable_to_non_nullable
as String,diaryVersion: null == diaryVersion ? _self.diaryVersion : diaryVersion // ignore: cast_nullable_to_non_nullable
as int,continuityState: null == continuityState ? _self.continuityState : continuityState // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}

}


/// Adds pattern-matching-related methods to [CharacterDetail].
extension CharacterDetailPatterns on CharacterDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CharacterDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CharacterDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CharacterDetail value)  $default,){
final _that = this;
switch (_that) {
case _CharacterDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CharacterDetail value)?  $default,){
final _that = this;
switch (_that) {
case _CharacterDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String city, @JsonKey(name: 'avatar_url')  String? avatarUrl, @JsonKey(name: 'voice_id')  String voiceId, @JsonKey(name: 'diary_version')  int diaryVersion, @JsonKey(name: 'continuity_state')  Map<String, dynamic> continuityState)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CharacterDetail() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.avatarUrl,_that.voiceId,_that.diaryVersion,_that.continuityState);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String city, @JsonKey(name: 'avatar_url')  String? avatarUrl, @JsonKey(name: 'voice_id')  String voiceId, @JsonKey(name: 'diary_version')  int diaryVersion, @JsonKey(name: 'continuity_state')  Map<String, dynamic> continuityState)  $default,) {final _that = this;
switch (_that) {
case _CharacterDetail():
return $default(_that.id,_that.name,_that.city,_that.avatarUrl,_that.voiceId,_that.diaryVersion,_that.continuityState);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String city, @JsonKey(name: 'avatar_url')  String? avatarUrl, @JsonKey(name: 'voice_id')  String voiceId, @JsonKey(name: 'diary_version')  int diaryVersion, @JsonKey(name: 'continuity_state')  Map<String, dynamic> continuityState)?  $default,) {final _that = this;
switch (_that) {
case _CharacterDetail() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.avatarUrl,_that.voiceId,_that.diaryVersion,_that.continuityState);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CharacterDetail extends CharacterDetail {
  const _CharacterDetail({required this.id, required this.name, required this.city, @JsonKey(name: 'avatar_url') this.avatarUrl, @JsonKey(name: 'voice_id') this.voiceId = 'Vivian', @JsonKey(name: 'diary_version') this.diaryVersion = 1, @JsonKey(name: 'continuity_state')  Map<String, dynamic> continuityState = const {}}): _continuityState = continuityState,super._();
  factory _CharacterDetail.fromJson(Map<String, dynamic> json) => _$CharacterDetailFromJson(json);

@override final  String id;
@override final  String name;
@override final  String city;
@override@JsonKey(name: 'avatar_url') final  String? avatarUrl;
@override@JsonKey(name: 'voice_id') final  String voiceId;
@override@JsonKey(name: 'diary_version') final  int diaryVersion;
 final  Map<String, dynamic> _continuityState;
@override@JsonKey(name: 'continuity_state') Map<String, dynamic> get continuityState {
  if (_continuityState is EqualUnmodifiableMapView) return _continuityState;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_continuityState);
}


/// Create a copy of CharacterDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CharacterDetailCopyWith<_CharacterDetail> get copyWith => __$CharacterDetailCopyWithImpl<_CharacterDetail>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CharacterDetailToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CharacterDetail&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.city, city) || other.city == city)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.voiceId, voiceId) || other.voiceId == voiceId)&&(identical(other.diaryVersion, diaryVersion) || other.diaryVersion == diaryVersion)&&const DeepCollectionEquality().equals(other.continuityState, _continuityState));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,city,avatarUrl,voiceId,diaryVersion,const DeepCollectionEquality().hash(_continuityState));
}

@override
String toString() {
    return 'CharacterDetail(id: $id, name: $name, city: $city, avatarUrl: $avatarUrl, voiceId: $voiceId, diaryVersion: $diaryVersion, continuityState: $continuityState)';
}


}

/// @nodoc
abstract mixin class _$CharacterDetailCopyWith<$Res> implements $CharacterDetailCopyWith<$Res> {
  factory _$CharacterDetailCopyWith(_CharacterDetail value, $Res Function(_CharacterDetail) _then) = __$CharacterDetailCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String city,@JsonKey(name: 'avatar_url') String? avatarUrl,@JsonKey(name: 'voice_id') String voiceId,@JsonKey(name: 'diary_version') int diaryVersion,@JsonKey(name: 'continuity_state') Map<String, dynamic> continuityState
});




}
/// @nodoc
class __$CharacterDetailCopyWithImpl<$Res>
    implements _$CharacterDetailCopyWith<$Res> {
  __$CharacterDetailCopyWithImpl(this._self, this._then);

  final _CharacterDetail _self;
  final $Res Function(_CharacterDetail) _then;

/// Create a copy of CharacterDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? city = null,Object? avatarUrl = freezed,Object? voiceId = null,Object? diaryVersion = null,Object? continuityState = null,}) {
  return _then(_CharacterDetail(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,voiceId: null == voiceId ? _self.voiceId : voiceId // ignore: cast_nullable_to_non_nullable
as String,diaryVersion: null == diaryVersion ? _self.diaryVersion : diaryVersion // ignore: cast_nullable_to_non_nullable
as int,continuityState: null == continuityState ? _self._continuityState : continuityState // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}


}

// dart format on

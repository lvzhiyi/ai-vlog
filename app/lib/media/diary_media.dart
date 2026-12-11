import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import 'package:ai_vlog_app/config/app_config.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';

String? resolveApiUrl(String? raw, {String? baseUrl}) {
  final effectiveBase = baseUrl ?? AppConfig.apiBaseUrl;
  final text = raw?.trim();
  if (text == null || text.isEmpty) return null;
  if (text.startsWith('oss://') || text.startsWith('mock://')) return null;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  if (uri.hasScheme) {
    return (uri.scheme == 'http' || uri.scheme == 'https') ? text : null;
  }
  if (!text.startsWith('/') || text.startsWith('//')) return null;
  final resolved = Uri.tryParse(effectiveBase)?.resolveUri(uri);
  if (resolved == null ||
      resolved.host.isEmpty ||
      !{'http', 'https'}.contains(resolved.scheme)) {
    return null;
  }
  return resolved.toString();
}

Uri? diaryVideoUri(String? raw, {String? baseUrl}) {
  final effectiveBase = baseUrl ?? AppConfig.apiBaseUrl;
  final text = raw?.trim();
  if (text == null || text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  if (uri.scheme == 'file') {
    return !kIsWeb && uri.host.isEmpty && uri.path.endsWith('.mp4')
        ? uri
        : null;
  }
  // The local renderer can return the host's absolute output path. A phone
  // may not have that file; check accessibility before opening the player.
  if (text.startsWith('/') &&
      text.contains('/output/') &&
      text.endsWith('/preview.mp4')) {
    return kIsWeb ? null : Uri.file(text);
  }
  if (uri.hasScheme && uri.scheme != 'https' && uri.scheme != 'http') {
    return null;
  }
  if (uri.path.isEmpty) return null;
  final resolved = Uri.tryParse(effectiveBase)?.resolveUri(uri);
  if (resolved == null ||
      resolved.host.isEmpty ||
      !{'http', 'https'}.contains(resolved.scheme)) {
    return null;
  }
  return resolved;
}

/// Shot durations define half-open caption intervals, including after a seek.
String diaryCaptionAt(List<VlogShot> shots, Duration position) {
  if (position.isNegative) return '';
  var endUs = 0;
  for (final shot in shots) {
    if (!shot.durationSec.isFinite || shot.durationSec <= 0) continue;
    endUs += (shot.durationSec * Duration.microsecondsPerSecond).round();
    if (position.inMicroseconds < endUs) {
      return shot.subtitleText.trim().isNotEmpty
          ? shot.subtitleText.trim()
          : shot.dialogueWithTags.replaceAll(RegExp(r'\[[^\]]*\]'), '').trim();
    }
  }
  return '';
}

String playbackTime(Duration time) =>
    '${time.inMinutes.toString().padLeft(2, '0')}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

Future<void> saveDiaryVideo(
  Uri source, {
  Future<Directory> Function() temporaryDirectory = getTemporaryDirectory,
  Future<void> Function(Uri, String) download = _downloadVideo,
  Future<void> Function(String) putVideo = Gal.putVideo,
}) async {
  if (kIsWeb) throw UnsupportedError('相册保存仅适用于设备端');
  if (source.scheme == 'file') {
    await putVideo(File.fromUri(source).path);
    return;
  }
  final cache = await temporaryDirectory();
  final scratch = await cache.createTemp('diary_export_');
  try {
    final file = File('${scratch.path}/diary.mp4');
    await download(source, file.path);
    if (await file.length() == 0) throw const FormatException('视频文件为空');
    await putVideo(file.path);
  } finally {
    await scratch.delete(recursive: true);
  }
}

String exportErrorMessage(Object error) {
  if (error is GalException) {
    return switch (error.type) {
      GalExceptionType.accessDenied => '无法保存：请在系统设置中允许添加照片与视频。',
      GalExceptionType.notEnoughSpace => '无法保存：设备储存空间不足。',
      GalExceptionType.notSupportedFormat => '此视频格式无法保存到相册。',
      GalExceptionType.unexpected => '保存失败，请稍后重试。',
    };
  }
  return '无法保存成片，请检查网络或设备相册后重试。';
}

Future<void> _downloadVideo(Uri uri, String path) async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 25),
      receiveTimeout: const Duration(seconds: 25),
    ),
  );
  try {
    await dio.downloadUri(
      uri,
      path,
      options: Options(validateStatus: (s) => s == HttpStatus.ok),
    );
  } finally {
    dio.close(force: true);
  }
}

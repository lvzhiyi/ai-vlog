import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'package:ai_vlog_app/media/diary_media.dart';

/// 基于 `video_player` 的轻量音频流试听播放器，支持拖动倍速时实时变调/变速预览。
class VoicePreviewPlayer {
  VideoPlayerController? _controller;
  String? _loadedUrl;

  final ValueNotifier<bool> isLoading = ValueNotifier(false);
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<String?> error = ValueNotifier(null);

  Future<void> playUrl(String rawUrl, {double speed = 1.0}) async {
    final resolved = resolveApiUrl(rawUrl) ?? rawUrl;
    final uri = Uri.tryParse(resolved);
    if (uri == null || !uri.hasScheme) {
      error.value = '试听音频地址无效';
      return;
    }

    isLoading.value = true;
    error.value = null;
    try {
      if (_loadedUrl != resolved || _controller == null) {
        await _disposeController();
        final ctrl = VideoPlayerController.networkUrl(uri);
        _controller = ctrl;
        _loadedUrl = resolved;
        ctrl.addListener(_onPlayerUpdate);
        await ctrl.initialize();
      }
      final ctrl = _controller;
      if (ctrl == null) return;
      await ctrl.setPlaybackSpeed(speed.clamp(0.6, 1.8));
      await ctrl.seekTo(Duration.zero);
      await ctrl.play();
      isPlaying.value = true;
    } catch (e) {
      error.value = '试听播放暂不可用（$e）';
      isPlaying.value = false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> setSpeedRealtime(double speed) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    try {
      await ctrl.setPlaybackSpeed(speed.clamp(0.6, 1.8));
    } catch (_) {
      // Ignore platform player speed errors on unsupported test hosts.
    }
  }

  Future<void> stop() async {
    final ctrl = _controller;
    if (ctrl == null) return;
    try {
      await ctrl.pause();
      await ctrl.seekTo(Duration.zero);
    } catch (_) {}
    isPlaying.value = false;
  }

  void _onPlayerUpdate() {
    final ctrl = _controller;
    if (ctrl == null) return;
    final val = ctrl.value;
    if (!val.isInitialized) return;
    if (!val.isPlaying && isPlaying.value) {
      isPlaying.value = false;
    }
  }

  Future<void> _disposeController() async {
    final old = _controller;
    _controller = null;
    _loadedUrl = null;
    if (old != null) {
      old.removeListener(_onPlayerUpdate);
      try {
        await old.dispose();
      } catch (_) {}
    }
  }

  void dispose() {
    unawaited(_disposeController());
    isLoading.dispose();
    isPlaying.dispose();
    error.dispose();
  }
}

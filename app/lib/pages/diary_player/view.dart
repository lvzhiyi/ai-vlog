import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:video_player/video_player.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';
import 'package:ai_vlog_app/widgets/business/diary_ledger.dart';
import 'package:ai_vlog_app/media/diary_media.dart';

class DiaryPlayerView extends StatelessWidget {
  const DiaryPlayerView({
    super.key,
    required this.entry,
    this.character,
    this.onCommit,
  });

  final Future<void> Function()? onCommit;
  final DiaryEntry entry;
  final CharacterDetail? character;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: AppTokens.ink,
      body: SheetBackdrop(
        child: _Playback(
          key: ValueKey((entry.id, entry.videoUrl)),
          onCommit: onCommit,
          entry: entry,
          character: character,
        ),
      ),
    ),
  );
}

class _Playback extends StatefulWidget {
  const _Playback({
    super.key,
    required this.entry,
    required this.character,
    this.onCommit,
  });
  final Future<void> Function()? onCommit;
  final DiaryEntry entry;
  final CharacterDetail? character;

  @override
  State<_Playback> createState() => _PlaybackState();
}

class _PlaybackState extends State<_Playback> {
  late final Uri? _source = diaryVideoUri(widget.entry.videoUrl);
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _saving = false;
  bool _committing = false;
  late var _entry = widget.entry;
  Future<void> _commit() async {
    if (_committing || _entry.status == 'committed') return;
    setState(() => _committing = true);
    try {
      await widget.onCommit!();
      if (mounted) {
        setState(
          () => _entry = DiaryEntry.fromJson({
            ..._entry.toJson(),
            'status': 'committed',
          }),
        );
        showMistToast(context, '已写入日记记忆');
      }
    } catch (_) {
      if (mounted) showMistToast(context, '写入失败，请刷新日记后重试');
    } finally {
      if (mounted) setState(() => _committing = false);
    }
  }

  bool _ledgerOpen = false;
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final uri = _source;
    if (uri == null) return;
    try {
      if (uri.scheme == 'file' && !await File.fromUri(uri).exists()) {
        throw const FileSystemException();
      }
      if (!mounted) return;
      final controller = _controller = uri.scheme == 'file'
          ? VideoPlayerController.file(File.fromUri(uri))
          : VideoPlayerController.networkUrl(uri);
      await controller.initialize().timeout(const Duration(seconds: 25));
      if (!mounted) return;
      setState(() {});
      if (!_ledgerOpen) await controller.play();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      if (controller.value.isPlaying) {
        await controller.pause();
      } else {
        if (controller.value.isCompleted) {
          await controller.seekTo(Duration.zero);
        }
        if (mounted) await controller.play();
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _openLedger() async {
    if (_ledgerOpen) return;
    _ledgerOpen = true;
    final controller = _controller;
    final wasPlaying = controller?.value.isPlaying ?? false;
    try {
      if (wasPlaying) await _toggle();
      if (!mounted) return;
      await showDiaryLedger(context, _entry, widget.character);
      if (mounted &&
          wasPlaying &&
          !_failed &&
          !(controller?.value.hasError ?? true)) {
        await _toggle();
      }
    } finally {
      _ledgerOpen = false;
    }
  }

  Future<void> _save() async {
    final uri = _source;
    if (_saving || uri == null) return;
    setState(() => _saving = true);
    try {
      await saveDiaryVideo(uri);
      if (mounted) showMistToast(context, '成片已保存至相册');
    } catch (e) {
      if (mounted) showMistToast(context, exportErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _drag = 0,
        onVerticalDragUpdate: (event) => _drag += event.delta.dy,
        onVerticalDragEnd: (event) {
          if (_drag < -36 || (event.primaryVelocity ?? 0) < -220) _openLedger();
        },
        child: Column(
          children: [
            Expanded(
              child: controller == null
                  ? _frame(null)
                  : ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      builder: (_, value, _) => _frame(value),
                    ),
            ),
            Padding(
              padding: EdgeInsets.zero,
              child: Material(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _openLedger,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 9, 16, 14),
                    child: Column(
                      children: [
                        Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xffdce2ea),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Day ${widget.entry.dayIndex} 记忆增量账本',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            DiaryStatusChip(_entry.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (widget.entry.diffSummary.isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTokens.box,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              widget.entry.diffSummary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        if (_entry.status != 'committed' &&
                            widget.onCommit != null)
                          SizedBox(
                            width: double.infinity,
                            child: TactileButton(
                              label: _committing ? '写入中…' : '确认写入日记记忆',
                              onTap: _committing ? null : _commit,
                            ),
                          ),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '上滑或轻点查看今日变更',
                            style: TextStyle(
                              color: AppTokens.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _frame(VideoPlayerValue? value) {
    final failed = _failed || (value?.hasError ?? false);
    final ready = !failed && (value?.isInitialized ?? false);
    final date = widget.entry.entryDate.replaceAll('-', '.');
    return Stack(
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: 9 / 16,
            child: ColoredBox(
              color: Colors.black,
              child: ready
                  ? _video(value!)
                  : Center(
                      child: _source != null && !failed
                          ? const CircularProgressIndicator(
                              color: AppTokens.blue,
                            )
                          : Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.videoOff,
                                    color: Colors.white54,
                                    size: 34,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    failed ? '无法播放成片，请检查文件或网络。' : '暂无可播放的成片',
                                    style: const TextStyle(color: Colors.white),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                    ),
            ),
          ),
        ),
        Positioned(
          top: 4,
          left: 8,
          right: 8,
          child: Row(
            children: [
              IconButton.filled(
                tooltip: '关闭播放器',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(LucideIcons.x, size: 19),
                onPressed: () => Navigator.maybePop(context),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      date.isEmpty ? 'Day ${widget.entry.dayIndex}' : date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: ready && !_saving && !kIsWeb ? _save : null,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTokens.ink,
                  disabledForegroundColor: AppTokens.muted,
                ),
                child: Text(_saving ? '保存中…' : '保存无水印'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _video(VideoPlayerValue value) {
    final controller = _controller!;
    final caption = diaryCaptionAt(widget.entry.shots, value.position);
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: value.aspectRatio,
            child: VideoPlayer(controller),
          ),
        ),
        Semantics(
          button: true,
          label: value.isPlaying ? '暂停播放' : '播放成片',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Center(
              child: !value.isPlaying
                  ? const Icon(
                      LucideIcons.circlePlay,
                      size: 54,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 6,
          child: Column(
            children: [
              if (caption.isNotEmpty)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      caption,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${playbackTime(value.position)} / ${playbackTime(value.duration)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    shadows: [Shadow(blurRadius: 3)],
                  ),
                ),
              ),
              VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                colors: const VideoProgressColors(
                  playedColor: AppTokens.blue,
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white24,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

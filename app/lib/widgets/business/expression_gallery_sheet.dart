import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';

const expressionSpecs = <(String key, String label, String hint)>[
  ('neutral', '日常松弛', '自然发呆 · 基准自拍'),
  ('happy', '开心笑场', '眉眼弯弯 · 轻松安利'),
  ('annoyed', '无语吐槽', '微皱眉头 · 嘴硬槽点'),
  ('sad', '疲惫委屈', '熬夜叹气 · 脆弱倾诉'),
];

Future<void> showExpressionGallerySheet(
  BuildContext context, {
  required CharacterStudioController vm,
}) => showMorphingSheet<void>(
  context,
  title: '喜怒哀乐情感定妆照',
  builder: (_, _) => _ExpressionGalleryBody(vm: vm),
);

class _ExpressionGalleryBody extends StatefulWidget {
  const _ExpressionGalleryBody({required this.vm});
  final CharacterStudioController vm;

  @override
  State<_ExpressionGalleryBody> createState() => _ExpressionGalleryBodyState();
}

class _ExpressionGalleryBodyState extends State<_ExpressionGalleryBody> {
  bool _running = false;
  int _progress = 0;
  String _stage = '';
  String? _activeKey;

  Future<void> _generate({List<String>? emotions}) async {
    if (_running) return;
    final c = widget.vm.activeCharacter;
    if (c == null) return;
    setState(() {
      _running = true;
      _progress = 8;
      _activeKey = emotions != null && emotions.length == 1
          ? emotions.first
          : null;
      _stage = emotions == null
          ? '正在生成 4 张同脸情感定妆照…'
          : '正在重抽「${expressionSpecs.firstWhere((e) => e.$1 == emotions.first).$2}」…';
    });
    try {
      var job = await widget.vm.startExpressionsGeneration(
        characterId: c.id,
        emotions: emotions,
      );
      while (!job.isTerminal && mounted) {
        setState(() {
          _progress = job.progress;
          _stage = job.stageMessage;
        });
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        job = await widget.vm.pollAssetJob(job.id, characterId: c.id);
      }
      if (!mounted) return;
      if (job.status == 'completed') {
        await widget.vm.refreshActiveCharacter(characterId: c.id);
        if (mounted) {
          AppHaptics.l3();
          showMistToast(context, '情感定妆照已更新');
        }
      } else {
        showMistToast(context, job.errorMessage ?? '生成失败，请重试');
      }
    } catch (e) {
      if (mounted) showMistToast(context, '生成异常：$e');
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
          _activeKey = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CharacterStudioController, CharacterStudioState>(
      bloc: widget.vm,
      builder: (context, state) {
        final c = state.activeCharacter;
        if (c == null) return const SizedBox.shrink();
        final sheets = c.expressionSheets;
        final maxH = MediaQuery.sizeOf(context).height * 0.72;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '保持同一张脸与生活氛围，为 ${c.name} 生成 4 套情绪自拍，既用于主页心情展示，也作为视频分镜情绪参考图。',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTokens.muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                if (_running) ...[
                  LinearProgressIndicator(
                    value: (_progress.clamp(0, 100)) / 100,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(99),
                    backgroundColor: AppTokens.ice,
                    color: AppTokens.azure,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_progress% · $_stage',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.azure,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.64,
                  ),
                  itemCount: expressionSpecs.length,
                  itemBuilder: (context, index) {
                    final (key, label, hint) = expressionSpecs[index];
                    final item = sheets[key];
                    final hasUrl =
                        item != null && resolveApiUrl(item.imageUrl) != null;
                    final busyThis = _running && _activeKey == key;
                    return Container(
                      decoration: BoxDecoration(
                        color: AppTokens.box,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: hasUrl
                              ? AppTokens.azure.withValues(alpha: 0.25)
                              : const Color(0xffe5e7eb),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (hasUrl)
                                  AppNetworkImage(
                                    url: item.imageUrl,
                                    fit: BoxFit.cover,
                                    fallback: _emptyExpressionPlaceholder(label),
                                  )
                                else
                                  _emptyExpressionPlaceholder(label),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.56,
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      label,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                if (busyThis)
                                  const ColoredBox(
                                    color: Color(0x66000000),
                                    child: Center(
                                      child: SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    hint,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTokens.muted,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(99),
                                  onTap: _running
                                      ? null
                                      : () {
                                          AppHaptics.l1();
                                          _generate(emotions: [key]);
                                        },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          LucideIcons.refreshCw,
                                          size: 12,
                                          color: _running
                                              ? AppTokens.muted
                                              : AppTokens.azure,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          hasUrl ? '重抽' : '生成',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: _running
                                                ? AppTokens.muted
                                                : AppTokens.azure,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                TactileButton(
                  label: _running
                      ? '正在绘制情感定妆照…'
                      : sheets.length == 4
                      ? '一键重绘全套 4 张情感照'
                      : '一键生成全套 4 张情感照',
                  icon: LucideIcons.sparkles,
                  dark: true,
                  onTap: _running ? null : () => _generate(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _emptyExpressionPlaceholder(String label) => ColoredBox(
    color: AppTokens.ice,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.smile, size: 28, color: AppTokens.azure),
          const SizedBox(height: 6),
          Text(
            '待生成 · $label',
            style: const TextStyle(fontSize: 11.5, color: AppTokens.azure),
          ),
        ],
      ),
    ),
  );
}

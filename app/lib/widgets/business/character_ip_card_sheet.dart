import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/expression_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/voice_studio_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/widgets/business/expression_gallery_sheet.dart'
    show expressionSpecs;
import 'package:ai_vlog_app/widgets/business/persona_editor_sheet.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';

Future<void> showCharacterIpCardSheet(
  BuildContext context, {
  required CharacterDetail character,
  CharacterStudioController? vm,
}) => showMorphingSheet<void>(
  context,
  title: 'AI 人物 IP 档案卡',
  builder: (ctx, _) => _CharacterIpCardBody(character: character, vm: vm),
);

class _CharacterIpCardBody extends StatelessWidget {
  const _CharacterIpCardBody({required this.character, this.vm});
  final CharacterDetail character;
  final CharacterStudioController? vm;

  @override
  Widget build(BuildContext context) {
    final c = character;
    final axes = c.personalityAxes;
    final sheets = c.expressionSheets;
    final archetypeLabel = switch (c.personaArchetype) {
      'sunny_chatter' => '元气碎碎念',
      'cool_deadpan' => '冷面毒舌派',
      'gentle_healer' => '温柔治愈系',
      'overthink_soft' => '社恐内耗型',
      _ => '松弛吐槽系',
    };

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xfff4f8ff), Color(0xffffffff)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xffe1ecfa)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        width: 64,
                        height: 82,
                        child: resolveApiUrl(c.activeHeroImageUrl) != null
                            ? AppNetworkImage(
                                url: c.activeHeroImageUrl!,
                                fit: BoxFit.cover,
                                fallback: _nameFallback(c),
                              )
                            : _nameFallback(c),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTokens.ice,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  archetypeLabel,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTokens.azure,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${c.city} · ${c.occupation.isEmpty ? '数字主理人' : c.occupation} · Day ${c.currentDayIndex}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTokens.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            c.bio.isNotEmpty
                                ? c.bio
                                : (c.toneStyle.isNotEmpty
                                      ? c.toneStyle
                                      : '每天记录一点真实生活切片的平行世界主理人'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  '四维性格坐标',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTokens.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                _AxisMeter('外向表达', axes.extroversion),
                _AxisMeter('情绪温度', axes.warmth),
                _AxisMeter('生活松弛', axes.chill),
                _AxisMeter('幽默吐槽', axes.humor),
                if (c.catchphrases.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final p in c.catchphrases)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: const Color(0xffe5e7eb)),
                          ),
                          child: Text(
                            '「$p」',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      LucideIcons.audioLines,
                      size: 14,
                      color: AppTokens.azure,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '声线 ${c.voiceId} · 语速 ${c.voiceParams.speed.toStringAsFixed(2)}x'
                        '${c.hasVoiceCloneRef ? ' · 已绑定克隆声纹' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (sheets.isNotEmpty) ...[
            SizedBox(
              height: 82,
              child: Row(
                children: [
                  for (final (key, label, _) in expressionSpecs)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (sheets[key] != null &&
                                  resolveApiUrl(sheets[key]!.imageUrl) != null)
                                AppNetworkImage(
                                  url: sheets[key]!.imageUrl,
                                  fit: BoxFit.cover,
                                  fallback: ColoredBox(
                                    color: AppTokens.ice,
                                    child: Center(
                                      child: Text(
                                        label,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                ColoredBox(
                                  color: AppTokens.ice,
                                  child: Center(
                                    child: Text(
                                      label,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppTokens.azure,
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned(
                                bottom: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (vm != null)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      showPersonaEditorSheet(context, vm: vm!);
                    },
                    icon: const Icon(LucideIcons.messageCircle, size: 15),
                    label: const Text('调性格'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      pushAtelierPage<void>(
                        context,
                        (_) => ExpressionAtelierPage(vm: vm!),
                      );
                    },
                    icon: const Icon(LucideIcons.smile, size: 15),
                    label: const Text('情感照'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      pushAtelierPage<void>(
                        context,
                        (_) => VoiceStudioPage(vm: vm!),
                      );
                    },
                    icon: const Icon(LucideIcons.slidersHorizontal, size: 15),
                    label: const Text('调音台'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _nameFallback(CharacterDetail c) => c.name == '林小夏'
      ? Image.asset('assets/prototype/linxiaoxia.jpg', fit: BoxFit.cover)
      : ColoredBox(
          color: AppTokens.ice,
          child: Center(
            child: Text(
              c.name.characters.take(1).toString(),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTokens.azure,
              ),
            ),
          ),
        );
}

class _AxisMeter extends StatelessWidget {
  const _AxisMeter(this.label, this.value);
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 62,
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppTokens.muted),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: value.clamp(0, 100) / 100,
              minHeight: 6,
              backgroundColor: AppTokens.ice,
              color: AppTokens.azure,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 26,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );
}

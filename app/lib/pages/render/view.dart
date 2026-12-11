import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';
import 'package:ai_vlog_app/router/app_routes.dart';
import 'package:ai_vlog_app/pages/daily_create/controller.dart';

class RenderStage extends StatelessWidget {
  const RenderStage({
    super.key,
    required this.vm,
    required this.character,
    required this.onCommit,
  });
  final Future<void> Function() onCommit;
  final DailyCreateController vm;
  final CharacterDetail? character;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTokens.canvas,
    extendBodyBehindAppBar: true,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      title: const Text('日记冲印室'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('后台等待', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTokens.night),
      child: SizedBox.expand(
        child: SafeArea(
          child: BlocBuilder<DailyCreateController, DailyCreateState>(
            bloc: vm,
            builder: (context, _) {
              final job = vm.renderJob;
              final p = (job?.progress ?? 0).clamp(0, 100);
              final done = job?.status == 'completed';
              final error = vm.errorMessage;
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 54,
                        backgroundColor: Colors.white54,
                        child: ClipOval(
                          child: SizedBox.square(
                            dimension: 94,
                            child: resolveApiUrl(character?.avatarUrl) != null
                                ? AppNetworkImage(
                                    url: character!.avatarUrl!,
                                    fit: BoxFit.cover,
                                    fallback: character?.name == '林小夏'
                                        ? Image.asset(
                                            'assets/prototype/linxiaoxia.jpg',
                                            fit: BoxFit.cover,
                                          )
                                        : const Icon(LucideIcons.userRound, size: 38),
                                  )
                                : character?.name == '林小夏'
                                ? Image.asset(
                                    'assets/prototype/linxiaoxia.jpg',
                                    fit: BoxFit.cover,
                                  )
                                : const ColoredBox(
                                    color: AppTokens.ice,
                                    child: Icon(LucideIcons.userRound, size: 38),
                                  ),
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(
                          '@${character?.name ?? '主理人'} · Day ${vm.currentDraft?.dayIndex ?? 1}',
                        ),
                      ),
                      Text(
                        '${character?.weather ?? ''} · ${character?.temperatureC ?? 20}° · 已读取昨日记忆',
                      ),
                      const SizedBox(height: 18),
                      Text(
                        done
                            ? '你的日记冲印好了'
                            : error != null
                            ? '冲印暂停'
                            : p < 35
                            ? '正在为镜头打光…'
                            : p < 75
                            ? '正在让角色开口说话…'
                            : '正在装订今天的记忆…',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      LinearProgressIndicator(
                        value: p / 100,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      Text('$p% · ${job?.stageMessage ?? '等待渲染队列'}'),
                      const SizedBox(height: 14),
                      Card(
                        child: Column(
                          children: [
                            for (final (threshold, label) in [
                              (0, '排好镜头与场景'),
                              (35, '合成画面与口语声线'),
                              (80, '装订今天的成片'),
                            ])
                              ListTile(
                                dense: true,
                                leading: Icon(
                                  done || p > threshold
                                      ? LucideIcons.circleCheck
                                      : LucideIcons.circle,
                                  color: AppTokens.azure,
                                ),
                                title: Text(label),
                              ),
                          ],
                        ),
                      ),
                      const Text('离开此页不会中断已提交的渲染'),
                      if (error != null) ...[
                        Text(error),
                        TactileButton(
                          label: '重试渲染',
                          onTap: vm.isBusy ? null : vm.startRender,
                        ),
                      ],
                      if (done && vm.currentDraft != null)
                        TactileButton(
                          label: '查看今日成片',
                          onTap: () {
                            final draft = vm.currentDraft!;
                            final entry = DiaryEntry.fromJson({
                              ...draft.toJson(),
                              'video_url':
                                  job?.outputVideoUrl ?? draft.videoUrl,
                              'status': draft.status == 'committed'
                                  ? 'committed'
                                  : 'rendered',
                            });
                            PlayerRoute(
                              entryId: entry.id,
                              $extra: (
                                onCommit: onCommit,
                                entry: entry,
                                character: character,
                              ),
                            ).push<void>(context);
                          },
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

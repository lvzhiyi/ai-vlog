import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:io';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ai_vlog_app/pages/profile/controller.dart';

import 'package:ai_vlog_app/config/app_config.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/business/character_hatch_wizard.dart';
import 'package:ai_vlog_app/widgets/business/server_config_sheet.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/progressive_frost.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';

const _orbs = {
  'silver': Color(0xffcdd1d6),
  'blue': Color(0xff2b9aff),
  'orange': Color(0xfff6aa71),
  'mint': Color(0xff83c9ac),
};
Widget creatorOrb(String choice, double size) {
  final color = _orbs[choice];
  if (color != null) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.4, -.5),
          radius: .96,
          colors: [
            Color.lerp(color, Colors.white, .55)!,
            Color.lerp(color, Colors.white, .32)!,
            color,
            Color.lerp(color, Colors.black, .4)!,
          ],
        ),
        boxShadow: const [AppTokens.shadow],
      ),
      child: Text(
        '1',
        style: TextStyle(
          color: choice == 'silver' ? AppTokens.ink : Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * .31,
        ),
      ),
    );
  }
  final placeholder = Icon(
    LucideIcons.userRound,
    color: AppTokens.azure,
    size: size * .65,
  );
  return ClipOval(
    child: SizedBox.square(
      dimension: size,
      child: choice == 'portrait'
          ? Image.asset('assets/prototype/linxiaoxia.jpg', fit: BoxFit.cover)
          : Image.file(
              File(choice),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    ),
  );
}

class AvatarCarousel extends StatefulWidget {
  const AvatarCarousel(this.avatar, {super.key});
  final CreatorAvatar avatar;
  @override
  State<AvatarCarousel> createState() => _AvatarCarouselState();
}

class _AvatarCarouselState extends State<AvatarCarousel> {
  late final items = [
    'portrait',
    ..._orbs.keys,
    if (!['portrait', ..._orbs.keys].contains(widget.avatar.value))
      widget.avatar.value,
  ];
  late final controller = PageController(
    viewportFraction: .23,
    initialPage: items.indexOf(widget.avatar.value).clamp(0, items.length - 1),
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> select(String choice) async {
    try {
      await widget.avatar.select(choice);
      if (mounted) showMistToast(context, '头像已更新');
    } catch (_) {
      if (mounted) showMistToast(context, '当前头像已更换，本地保存失败');
    }
  }

  Future<void> pick() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 960,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;
      final dir = await getApplicationSupportDirectory();
      final path =
          '${dir.path}/creator-${DateTime.now().microsecondsSinceEpoch}.jpg';
      await picked.saveTo(path);
      if (!mounted) return;
      setState(() => items.add(path));
      controller.jumpToPage(items.length - 1);
      await select(path);
    } catch (_) {
      if (mounted) showMistToast(context, '未能读取所选照片');
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 130,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: controller,
              itemCount: items.length,
              onPageChanged: (i) {
                AppHaptics.l1();
                select(items[i]);
              },
              itemBuilder: (_, i) => AnimatedBuilder(
                animation: controller,
                builder: (_, _) {
                  final page =
                      controller.hasClients &&
                          controller.position.haveDimensions
                      ? controller.page ?? controller.initialPage.toDouble()
                      : controller.initialPage.toDouble();
                  final delta = (page - i).abs().clamp(0.0, 2.0);
                  final diameter = delta < 1
                      ? 94 - 44 * delta
                      : 50 - 4 * (delta - 1);
                  return GestureDetector(
                    onTap: () => controller.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                    ),
                    child: Center(
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: delta * 1.5,
                          sigmaY: delta * 1.5,
                        ),
                        child: OverflowBox(
                          maxWidth: 94,
                          maxHeight: 94,
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: creatorOrb(items[i], diameter),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            for (final left in [true, false])
              Positioned(
                top: 0,
                bottom: 0,
                left: left ? 0 : null,
                right: left ? null : 0,
                width: 68,
                child: ProgressiveFrost(
                  edge: left ? AxisDirection.right : AxisDirection.left,
                  radius: 8,
                  solidUntil: .35,
                  tint: LinearGradient(
                    begin: left ? Alignment.centerLeft : Alignment.centerRight,
                    end: left ? Alignment.centerRight : Alignment.centerLeft,
                    stops: const [0, .55, 1],
                    colors: const [
                      Color(0xebffffff),
                      Color(0x73ffffff),
                      Color(0x00ffffff),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      const Text('@lin_creator'),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton.tonalIcon(
            onPressed: pick,
            icon: const Icon(LucideIcons.images, size: 16),
            label: const Text('从相册添加照片'),
          ),
        ),
      ),
    ],
  );
}

class CreatorProfile extends StatefulWidget {
  const CreatorProfile({
    super.key,
    required this.avatar,
    required this.vm,
    required this.onHatch,
  });
  final CreatorAvatar avatar;
  final CharacterStudioController vm;
  final ValueChanged<BuildContext> onHatch;

  @override
  State<CreatorProfile> createState() => _CreatorProfileState();
}

class _CreatorProfileState extends State<CreatorProfile> {
  static const _bg = Color(0xFFF4F5F7);
  static const _muted = Color(0xFF7B828E);
  static const _iconMuted = Color(0xFF555D6B);
  static const _chevronColor = Color(0xFFA0A7B3);
  bool _draftGuard = true;

  void _openEdit(BuildContext ctx) => showMorphingSheet<void>(
    ctx,
    title: '编辑头像',
    horizontalPadding: 0,
    builder: (_, _) => AvatarCarousel(widget.avatar),
  );

  void _openInfoSheet(BuildContext ctx, String title, String message) {
    showMorphingSheet<void>(
      ctx,
      title: title,
      builder: (_, _) => Text(
        message,
        style: const TextStyle(fontSize: 14, height: 1.55, color: _iconMuted),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: _bg,
      body: SheetBackdrop(
        child: Builder(
          builder: (ctx) => Stack(
            children: [
              BlocBuilder<CreatorAvatar, String>(
                bloc: widget.avatar,
                builder: (_, _) =>
                    BlocBuilder<CharacterStudioController, CharacterStudioState>(
                      bloc: widget.vm,
                      builder: (_, _) => ListView(
                        padding: EdgeInsets.fromLTRB(
                          18,
                          safe.top + 16,
                          18,
                          safe.bottom + 32,
                        ),
                        children: [
                          Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                GestureDetector(
                                  onTap: () => _openEdit(ctx),
                                  child: creatorOrb(widget.avatar.value, 96),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Tooltip(
                                    message: '编辑头像',
                                    child: DecoratedBox(
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Color(0x160F1C2E),
                                            blurRadius: 10,
                                            offset: Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.white,
                                        shape: const CircleBorder(),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                          onTap: () => _openEdit(ctx),
                                          child: const SizedBox(
                                            width: 30,
                                            height: 30,
                                            child: Icon(
                                              LucideIcons.pencil,
                                              size: 14,
                                              color: AppTokens.ink,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 26),
                          _ProfileCardGroup(
                            children: [
                              _ProfileRow(
                                leadingIcon: LucideIcons.award,
                                title: '创作者计划',
                                subtitle: '标准创作者 · 10s 真实声纹克隆（二期）',
                                onTap: () => _openInfoSheet(
                                  ctx,
                                  '创作者计划',
                                  '当前为标准创作者，包含每日分镜生成与云端视频冲印。10s 真实声纹克隆将在二期抢先体验开放。',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Padding(
                            padding: EdgeInsets.only(left: 14, bottom: 8),
                            child: Text(
                              '主理人账号',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: _muted,
                              ),
                            ),
                          ),
                          _ProfileCardGroup(
                            children: [
                              _ProfileRow(
                                leadingWidget: creatorOrb(widget.avatar.value, 32),
                                title: '@lin_creator',
                                subtitle:
                                    '个人主理人 · ${widget.vm.characters.length} 位角色',
                                onTap: () => _openEdit(ctx),
                              ),
                              const _ProfileDivider(),
                              _ProfileRow(
                                leadingIcon: LucideIcons.briefcase,
                                title: '孵化新角色',
                                trailing: const Icon(
                                  LucideIcons.plus,
                                  size: 20,
                                  color: _muted,
                                ),
                                onTap: () => widget.onHatch(ctx),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _ProfileCardGroup(
                            children: [
                              _ProfileRow(
                                leadingIcon: LucideIcons.gift,
                                title: '邀请码与创作者权益',
                                subtitle: '解锁更多高清渲染与专属权益',
                                onTap: () => _openInfoSheet(
                                  ctx,
                                  '邀请码与创作者权益',
                                  '当前版本暂未开放邀请码兑换，敬请期待。',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _ProfileCardGroup(
                            children: [
                              _ProfileRow(
                                leadingIcon: LucideIcons.lock,
                                title: '记忆安全与隐私',
                                onTap: () => _openInfoSheet(
                                  ctx,
                                  '记忆安全与隐私',
                                  '分镜草稿不会自动写入角色记忆，确认写入后才会推进天数。',
                                ),
                              ),
                              const _ProfileDivider(),
                              _ProfileRow(
                                leadingIcon: LucideIcons.server,
                                title: '后端服务器地址',
                                subtitle: AppConfig.apiBaseUrl,
                                onTap: () => showServerConfigSheet(
                                  ctx,
                                  onSaved: () => widget.vm.loadInitial(),
                                ),
                              ),
                              const _ProfileDivider(),
                              _ProfileRow(
                                leadingIcon: LucideIcons.fileText,
                                title: '成片导出与账单',
                                onTap: () => _openInfoSheet(
                                  ctx,
                                  '成片导出与账单',
                                  '打开已完成日记，可在播放器中保存无水印视频。',
                                ),
                              ),
                              const _ProfileDivider(),
                              _ProfileRow(
                                leadingIcon: LucideIcons.bell,
                                title: '渲染完成提醒',
                                onTap: () => _openInfoSheet(
                                  ctx,
                                  '渲染完成提醒',
                                  '当前版本暂未开放推送通知。',
                                ),
                              ),
                              const _ProfileDivider(),
                              _ProfileRow(
                                leadingIcon: LucideIcons.circleHelp,
                                title: '获取帮助',
                                onTap: () => _openInfoSheet(
                                  ctx,
                                  '获取帮助',
                                  '如遇连接或渲染问题，可在「后端服务器地址」检查服务状态并重试。',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _ProfileCardGroup(
                            children: [
                              _ProfileRow(
                                leadingIcon: LucideIcons.eyeOff,
                                title: '草稿记忆保护',
                                subtitle: '分镜草稿确认前不写入角色记忆',
                                trailing: CupertinoSwitch(
                                  value: _draftGuard,
                                  activeTrackColor: AppTokens.ink,
                                  onChanged: (v) {
                                    AppHaptics.l1();
                                    setState(() => _draftGuard = v);
                                  },
                                ),
                                onTap: () {
                                  AppHaptics.l1();
                                  setState(() => _draftGuard = !_draftGuard);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: safe.top + 72,
                child: ProgressiveFrost(
                  edge: AxisDirection.down,
                  radius: 16,
                  solidUntil: 0.45,
                  tint: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.45, 0.8, 1.0],
                    colors: [
                      _bg.withValues(alpha: 0.94),
                      _bg.withValues(alpha: 0.72),
                      _bg.withValues(alpha: 0.22),
                      _bg.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: safe.top + 8,
                left: 18,
                child: Tooltip(
                  message: '返回',
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x120F1C2E),
                          blurRadius: 14,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          AppHaptics.l1();
                          Navigator.pop(ctx);
                        },
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            LucideIcons.chevronLeft,
                            size: 22,
                            color: AppTokens.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCardGroup extends StatelessWidget {
  const _ProfileCardGroup({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A0F1C2E),
          blurRadius: 20,
          offset: Offset(0, 6),
        ),
        BoxShadow(
          color: Color(0x050F1C2E),
          blurRadius: 4,
          offset: Offset(0, 1),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    ),
  );
}

class _ProfileDivider extends StatelessWidget {
  const _ProfileDivider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    thickness: 0.8,
    color: Color(0xFFF0F2F5),
  );
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    this.leadingIcon,
    this.leadingWidget,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData? leadingIcon;
  final Widget? leadingWidget;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    return InkWell(
      onTap: onTap,
      splashColor: const Color(0x0A0F1C2E),
      highlightColor: const Color(0x060F1C2E),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 20,
          vertical: hasSubtitle ? 16 : 15.5,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Center(
                child:
                    leadingWidget ??
                    Icon(
                      leadingIcon,
                      size: 21,
                      color: _CreatorProfileState._iconMuted,
                    ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppTokens.ink,
                      height: 1.25,
                    ),
                  ),
                  if (hasSubtitle) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: _CreatorProfileState._muted,
                        height: 1.25,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing ??
                const Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: _CreatorProfileState._chevronColor,
                ),
          ],
        ),
      ),
    );
  }
}

class HatchForm extends StatelessWidget {
  const HatchForm({super.key, required this.vm, required this.onCreated});
  final CharacterStudioController vm;
  final VoidCallback onCreated;

  @override
  Widget build(BuildContext context) =>
      CharacterHatchWizard(vm: vm, onCreated: onCreated);
}

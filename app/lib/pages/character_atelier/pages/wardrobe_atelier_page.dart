import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';

/// B4 · 常驻衣橱管理 — 1:1 port of `buildB4WardrobeHtml`.
class WardrobeAtelierPage extends StatefulWidget {
  const WardrobeAtelierPage({super.key, required this.vm});
  final CharacterStudioController vm;

  @override
  State<WardrobeAtelierPage> createState() => _WardrobeAtelierPageState();
}

class _WardrobeAtelierPageState extends State<WardrobeAtelierPage> {
  final Set<String> _selectedIds = {};
  List<MediaLibraryCategory> _categories = const [];
  List<MediaLibraryItem> _outfits = const [];
  String _activeCat = '';
  bool _loadingOutfits = true;
  int _dirty = 0;

  @override
  void initState() {
    super.initState();
    final items = widget.vm.activeCharacter?.wardrobe ?? const <WardrobeItem>[];
    if (items.isNotEmpty) {
      _selectedIds.add(items.first.itemId);
    }
    _loadOutfits('');
  }

  Future<void> _loadOutfits(String category) async {
    setState(() => _loadingOutfits = true);
    try {
      final page = await widget.vm.repository.listOutfits(
        category: category,
        limit: 18,
      );
      if (!mounted) return;
      setState(() {
        if (page.categories.isNotEmpty) {
          _categories = page.categories;
          if (_activeCat.isEmpty && category.isEmpty) {
            _activeCat = '';
          }
        }
        _outfits = page.items;
        _loadingOutfits = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingOutfits = false);
    }
  }

  String _fallbackAssetFor(int idx) => switch (idx % 3) {
        0 => 'assets/prototype/wardrobe_knit.png',
        1 => 'assets/prototype/wardrobe_mug.png',
        _ => 'assets/prototype/mood_desk.png',
      };

  Future<void> _addFromLibrary(MediaLibraryItem item) async {
    final c = widget.vm.activeCharacter;
    if (c == null) return;
    final exists = c.wardrobe.any(
      (w) => w.name == item.name || w.refImageUri.contains(item.id),
    );
    if (exists) {
      showMistToast(context, '「${item.name}」已在衣橱中');
      return;
    }
    AppHaptics.l1();
    final updated = await widget.vm.addWardrobeItem(
      name: item.name,
      category: item.category.isEmpty ? 'top' : item.category,
      outfitRefId: item.id,
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() => _dirty++);
      showMistToast(context, '已添加「${item.name}」到常驻衣橱');
    } else {
      showMistToast(context, widget.vm.errorMessage ?? '添加失败');
    }
  }

  Future<void> _uploadCustomOutfit() async {
    final c = widget.vm.activeCharacter;
    if (c == null || c.wardrobe.isEmpty) {
      showMistToast(context, '请先从库中添加至少一件单品后再替换照片');
      return;
    }
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 85,
      );
      if (xfile == null || !mounted) return;
      final bytes = await xfile.readAsBytes();
      final mime = xfile.path.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg';
      final updated = await widget.vm.uploadWardrobeImage(
        c.wardrobe.first.itemId,
        bytes,
        mime,
      );
      if (mounted && updated != null) {
        setState(() => _dirty++);
        showMistToast(context, '已更新自定义穿搭图片');
      }
    } catch (_) {
      if (mounted) showMistToast(context, '无法读取相册图片');
    }
  }

  Future<bool> _save() async {
    final c = widget.vm.activeCharacter;
    if (c != null) {
      widget.vm.recordAdjustment(c.id, '整理了常驻衣橱（共 ${c.wardrobe.length} 件）');
    }
    showMistToast(context, '已保存并同步至连续性记忆');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CharacterStudioController, CharacterStudioState>(
      bloc: widget.vm,
      builder: (context, _) {
        final c = widget.vm.activeCharacter;
        final wardrobe = c?.wardrobe ?? const <WardrobeItem>[];
        final cats = _categories.isNotEmpty
            ? _categories
            : const [
                MediaLibraryCategory(name: '春', count: 0),
                MediaLibraryCategory(name: '夏', count: 0),
                MediaLibraryCategory(name: '秋', count: 0),
                MediaLibraryCategory(name: '冬', count: 0),
              ];

        return AtelierDetailScaffold(
          title: '常驻衣橱管理',
          dirtyCount: _dirty,
          onSave: _save,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                '角色当前衣橱',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.muted,
                ),
              ),
            ),
            if (wardrobe.isEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(18),
                decoration: AtelierStyle.softCard(),
                child: const Text(
                  '当前衣橱还没有单品，可以从下方「AI 衣服库」挑选添加。',
                  style: TextStyle(fontSize: 12.5, color: AtelierStyle.muted),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.94,
                  ),
                  itemCount: wardrobe.length,
                  itemBuilder: (_, idx) {
                    final w = wardrobe[idx];
                    final active = _selectedIds.contains(w.itemId);
                    final tilt = idx.isEven ? -0.021 : 0.021; // ±1.2deg
                    final fb = Image.asset(
                      _fallbackAssetFor(idx),
                      fit: BoxFit.cover,
                    );
                    return Transform.rotate(
                      angle: tilt,
                      child: GestureDetector(
                        onTap: () {
                          AppHaptics.l1();
                          setState(() {
                            if (!_selectedIds.remove(w.itemId)) {
                              _selectedIds.add(w.itemId);
                            }
                            _dirty++;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: active ? const Color(0xFFF0F8FF) : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: active ? AtelierStyle.skyMid : Colors.transparent,
                              width: 2,
                            ),
                            boxShadow: const [AtelierStyle.softShadow],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                  height: 96,
                                  width: double.infinity,
                                  child: w.refImageUri.isNotEmpty
                                      ? AppNetworkImage(
                                          url: w.refImageUri,
                                          fit: BoxFit.cover,
                                          fallback: fb,
                                        )
                                      : fb,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                w.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AtelierStyle.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '出现 ${w.wearCount} 次 · ${active ? '已设为今日穿搭' : '轻点启用'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AtelierStyle.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

            // AI 衣服库添加 card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AtelierStyle.softCard(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '从 AI 衣服库添加',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AtelierStyle.ink,
                        ),
                      ),
                      GestureDetector(
                        onTap: _uploadCustomOutfit,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'AI图库 / 衣服',
                              style: TextStyle(fontSize: 10.5, color: AtelierStyle.muted),
                            ),
                            SizedBox(width: 4),
                            Icon(LucideIcons.upload, size: 12, color: AtelierStyle.azure),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cat in cats) ...[
                          GestureDetector(
                            onTap: () {
                              AppHaptics.l1();
                              final next = _activeCat == cat.name ? '' : cat.name;
                              setState(() => _activeCat = next);
                              _loadOutfits(next);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _activeCat == cat.name
                                    ? AtelierStyle.ink
                                    : AtelierStyle.dial,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                cat.name,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _activeCat == cat.name
                                      ? Colors.white
                                      : AtelierStyle.muted,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loadingOutfits)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (_outfits.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          const Text(
                            '当前分类暂无服饰，切换分类或点击右上角上传穿搭照',
                            style: TextStyle(fontSize: 11.5, color: AtelierStyle.faint),
                          ),
                        ],
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 0.78,
                      ),
                      itemCount: _outfits.length,
                      itemBuilder: (_, idx) {
                        final it = _outfits[idx];
                        final added = wardrobe.any(
                          (w) =>
                              w.name == it.name || w.refImageUri.contains(it.id),
                        );
                        final url = it.thumbUrl.isNotEmpty
                            ? it.thumbUrl
                            : it.imageUrl;
                        return GestureDetector(
                          onTap: () => _addFromLibrary(it),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AtelierStyle.box,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: added
                                    ? AtelierStyle.skyMid
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: ColoredBox(
                                      color: Colors.white,
                                      child: SizedBox.expand(
                                        child: AppNetworkImage(
                                          url: url,
                                          fit: BoxFit.contain,
                                          fallback: Image.asset(
                                            _fallbackAssetFor(idx),
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  added ? '✓ 已加入' : it.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AtelierStyle.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

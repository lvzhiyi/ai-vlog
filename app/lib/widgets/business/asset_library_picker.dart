import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';

typedef LibraryLoader =
    Future<MediaLibraryPage> Function({
      String category,
      String query,
      int offset,
      int limit,
    });

String imageMimeFromPath(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

Future<(List<int>, String)?> pickGalleryImageBytes() async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1536,
    imageQuality: 90,
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  return (bytes, imageMimeFromPath(picked.path));
}

Future<(List<int>, String)?> pickVoiceVideoSampleBytes({
  ImageSource source = ImageSource.camera,
}) async {
  final picked = await ImagePicker().pickVideo(
    source: source,
    maxDuration: const Duration(seconds: 30),
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  final lower = picked.path.toLowerCase();
  final mime = lower.endsWith('.mov') ? 'video/quicktime' : 'video/mp4';
  return (bytes, mime);
}

Future<MediaLibraryItem?> showAssetLibraryPickerSheet(
  BuildContext context, {
  required String title,
  required LibraryLoader loader,
  Map<String, String> categoryLabels = const {},
  String? selectedId,
  Future<void> Function(List<int> bytes, String contentType)? onUploadLocal,
}) => showMorphingSheet<MediaLibraryItem>(
  context,
  title: title,
  builder: (ctx, _) => _AssetLibraryPickerBody(
    loader: loader,
    categoryLabels: categoryLabels,
    selectedId: selectedId,
    onUploadLocal: onUploadLocal,
    onSelected: (item) => Navigator.pop(ctx, item),
    onUploaded: () => Navigator.pop(ctx),
  ),
);

class _AssetLibraryPickerBody extends StatefulWidget {
  const _AssetLibraryPickerBody({
    required this.loader,
    required this.categoryLabels,
    required this.selectedId,
    required this.onUploadLocal,
    required this.onSelected,
    required this.onUploaded,
  });

  final LibraryLoader loader;
  final Map<String, String> categoryLabels;
  final String? selectedId;
  final Future<void> Function(List<int> bytes, String contentType)? onUploadLocal;
  final ValueChanged<MediaLibraryItem> onSelected;
  final VoidCallback onUploaded;

  @override
  State<_AssetLibraryPickerBody> createState() =>
      _AssetLibraryPickerBodyState();
}

class _AssetLibraryPickerBodyState extends State<_AssetLibraryPickerBody> {
  static const int _pageSize = 18;
  String _category = '';
  String _query = '';
  int _offset = 0;
  bool _loading = true;
  bool _uploading = false;
  String? _error;
  MediaLibraryPage? _page;
  Timer? _debounce;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    final ticket = ++_ticket;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.loader(
        category: _category,
        query: _query.trim(),
        offset: _offset,
        limit: _pageSize,
      );
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _page = page;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _uploadLocal() async {
    if (widget.onUploadLocal == null || _uploading) return;
    setState(() => _uploading = true);
    try {
      final picked = await pickGalleryImageBytes();
      if (picked == null || !mounted) return;
      await widget.onUploadLocal!(picked.$1, picked.$2);
      if (!mounted) return;
      AppHaptics.l2();
      widget.onUploaded();
    } catch (e) {
      if (mounted) {
        setState(() => _error = '上传失败：$e');
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;
    final totalCount =
        page?.categories.fold<int>(0, (sum, c) => sum + c.count) ?? 0;
    final total = page?.total ?? 0;
    final totalPages = ((total + _pageSize - 1) ~/ _pageSize).clamp(1, 9999);
    final currentPage = (_offset ~/ _pageSize) + 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onUploadLocal != null) ...[
          FilledButton.tonalIcon(
            onPressed: _uploading ? null : _uploadLocal,
            icon: const Icon(LucideIcons.images, size: 17),
            label: Text(_uploading ? '正在上传…' : '从相册上传本地图片'),
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          decoration: const InputDecoration(
            hintText: '搜索文件名编号…',
            prefixIcon: Icon(LucideIcons.search, size: 17),
            isDense: true,
          ),
          onChanged: (value) {
            _query = value;
            _offset = 0;
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 220), _fetch);
          },
        ),
        const SizedBox(height: 10),
        if (page != null && page.categories.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(
                      totalCount > 0 ? '全部 ($totalCount)' : '全部',
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: _category.isEmpty,
                    onSelected: (_) {
                      AppHaptics.l1();
                      setState(() {
                        _category = '';
                        _offset = 0;
                      });
                      _fetch();
                    },
                  ),
                ),
                for (final cat in page.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        '${widget.categoryLabels[cat.name] ?? cat.name} (${cat.count})',
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: _category == cat.name,
                      onSelected: (_) {
                        AppHaptics.l1();
                        setState(() {
                          _category = cat.name;
                          _offset = 0;
                        });
                        _fetch();
                      },
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xffd65a4f), fontSize: 12.5),
            ),
          )
        else if (_loading && page == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (page == null || page.items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                '暂无匹配的参考图，请检查 AI Studio 图库或更换筛选条件',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTokens.muted, fontSize: 13),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: page.items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (_, index) {
              final item = page.items[index];
              final selected = item.id == widget.selectedId;
              return GestureDetector(
                onTap: () {
                  AppHaptics.l1();
                  widget.onSelected(item);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTokens.box,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? AppTokens.azure : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(
                        url: item.thumbUrl,
                        fit: BoxFit.cover,
                        fallback: const ColoredBox(
                          color: AppTokens.ice,
                          child: Icon(
                            LucideIcons.image,
                            color: AppTokens.azure,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          color: Colors.black54,
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        if (page != null && page.total > _pageSize) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _offset == 0 || _loading
                    ? null
                    : () {
                        setState(() {
                          _offset = (_offset - _pageSize).clamp(0, total);
                        });
                        _fetch();
                      },
                child: const Text('上一页'),
              ),
              Text(
                '第 $currentPage / $totalPages 页 · 共 $total 张',
                style: const TextStyle(color: AppTokens.muted, fontSize: 12),
              ),
              TextButton(
                onPressed: _loading || _offset + _pageSize >= total
                    ? null
                    : () {
                        setState(() => _offset += _pageSize);
                        _fetch();
                      },
                child: const Text('下一页'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

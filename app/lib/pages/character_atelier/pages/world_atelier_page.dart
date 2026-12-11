import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';

/// B5 · 生活世界设置 — 1:1 port of `buildB5WorldHtml`.
class WorldAtelierPage extends StatefulWidget {
  const WorldAtelierPage({super.key, required this.vm});
  final CharacterStudioController vm;

  @override
  State<WorldAtelierPage> createState() => _WorldAtelierPageState();
}

class _WorldAtelierPageState extends State<WorldAtelierPage> {
  static const _roomPresets = [
    ('木质复古书桌', 'assets/prototype/mood_desk.png'),
    ('雨夜暖灯窗台', 'assets/prototype/mood_rain.png'),
    ('阳光森系角落', 'assets/prototype/wardrobe_knit.png'),
  ];

  static const _petPresets = [
    ('银渐层', 'assets/prototype/pet_cat_1.png'),
    ('胖狸花猫', 'assets/prototype/pet_cat_2.png'),
  ];

  late String _roomLabel;
  late String _roomAsset;
  String? _remoteRoomUrl;
  Uint8List? _customRoomBytes;
  String _roomPhotoMime = 'image/jpeg';

  late bool _hasPet;
  late TextEditingController _petCtrl;
  String _petSpecies = '银渐层';
  String _petAsset = 'assets/prototype/pet_cat_1.png';
  String? _remotePetUrl;
  Uint8List? _customPetBytes;
  String _petPhotoMime = 'image/jpeg';

  late TextEditingController _cityCtrl;
  bool _weatherSync = true;
  int _dirty = 0;

  @override
  void initState() {
    super.initState();
    final c = widget.vm.activeCharacter;
    final tag = c != null && c.worldviewTags.isNotEmpty
        ? c.worldviewTags.first
        : '木质复古书桌';
    final matched = _roomPresets.where((r) => r.$1 == tag);
    _roomLabel = tag;
    _roomAsset = matched.isNotEmpty ? matched.first.$2 : _roomPresets.first.$2;
    final sceneUrl = c?.primarySceneImageUrl ?? '';
    _remoteRoomUrl = sceneUrl.isNotEmpty ? sceneUrl : null;

    _hasPet = c != null && c.pets.isNotEmpty;
    final firstPet = c != null && c.pets.isNotEmpty ? c.pets.first : null;
    _petCtrl = TextEditingController(text: firstPet?.name ?? '麻薯');
    _petSpecies = (firstPet?.species ?? '').isNotEmpty ? firstPet!.species : '银渐层';
    final matchedPet = _petPresets.where((p) => p.$1 == _petSpecies);
    if (matchedPet.isNotEmpty) _petAsset = matchedPet.first.$2;
    final petUrl = c?.primaryPetImageUrl ?? '';
    _remotePetUrl = petUrl.isNotEmpty ? petUrl : null;

    _cityCtrl = TextEditingController(text: c?.city ?? '上海');
  }

  @override
  void dispose() {
    _petCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isRoom) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final mime = file.path.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg';
      AppHaptics.l1();
      setState(() {
        if (isRoom) {
          _customRoomBytes = bytes;
          _roomPhotoMime = mime;
          _remoteRoomUrl = null;
          _roomLabel = '自定义房间实景';
        } else {
          _customPetBytes = bytes;
          _petPhotoMime = mime;
          _remotePetUrl = null;
        }
        _dirty++;
      });
    } catch (_) {
      if (mounted) showMistToast(context, '无法打开相册');
    }
  }

  Future<bool> _save() async {
    final c = widget.vm.activeCharacter;
    if (c == null) return false;
    final petName = _petCtrl.text.trim().isEmpty ? '麻薯' : _petCtrl.text.trim();
    final city = _cityCtrl.text.trim().isEmpty ? c.city : _cityCtrl.text.trim();

    final updated = await widget.vm.updateProfile(
      CharacterProfilePatch(
        city: city,
        worldviewTags: [_roomLabel],
        hasPet: _hasPet,
        petName: _hasPet ? petName : null,
        petSpecies: _hasPet ? _petSpecies : null,
      ),
      summary: _hasPet
          ? '生活世界：$city · $_roomLabel · 伴侣 $petName'
          : '生活世界：$city · $_roomLabel',
    );
    if (!mounted) return false;
    if (updated == null) {
      showMistToast(context, widget.vm.errorMessage ?? '保存失败');
      return false;
    }

    if (_customRoomBytes != null) {
      await widget.vm.uploadSceneImage(
        updated.primarySceneId,
        _customRoomBytes!,
        _roomPhotoMime,
      );
    }
    if (_hasPet && _customPetBytes != null) {
      await widget.vm.uploadPetImage(_customPetBytes!, _petPhotoMime);
    }
    if (_weatherSync) {
      try {
        await widget.vm.syncActiveWeather();
      } catch (_) {}
    }
    if (!mounted) return false;
    showMistToast(context, '已保存并同步至连续性记忆');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.vm.activeCharacter;
    final cityText = c?.city ?? '上海';
    final weatherText = c?.weather ?? '晴转多云';

    return AtelierDetailScaffold(
      title: '生活世界设置',
      dirtyCount: _dirty,
      onSave: _save,
      children: [
        // 154px Room Hero
        Container(
          height: 154,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [AtelierStyle.softShadow],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _customRoomBytes != null
                  ? Image.memory(_customRoomBytes!, fit: BoxFit.cover)
                  : (_remoteRoomUrl != null
                      ? AppNetworkImage(
                          url: _remoteRoomUrl!,
                          fit: BoxFit.cover,
                          fallback: Image.asset(_roomAsset, fit: BoxFit.cover),
                        )
                      : Image.asset(_roomAsset, fit: BoxFit.cover)),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.65),
                      Colors.black.withValues(alpha: 0.15),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '常驻房间场景',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AtelierStyle.sky,
                          ),
                        ),
                        Text(
                          _roomLabel,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => _pickImage(true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Text(
                          '换房间图',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Room Presets Card
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: AtelierStyle.softCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '切换房间示例',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.muted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < _roomPresets.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AppHaptics.l1();
                          setState(() {
                            _roomLabel = _roomPresets[i].$1;
                            _roomAsset = _roomPresets[i].$2;
                            _customRoomBytes = null;
                            _remoteRoomUrl = null;
                            _dirty++;
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _roomLabel == _roomPresets[i].$1 &&
                                      _customRoomBytes == null
                                  ? AtelierStyle.skyMid
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              Image.asset(
                                _roomPresets[i].$2,
                                height: 54,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                              Container(
                                width: double.infinity,
                                color: AtelierStyle.box,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 4,
                                ),
                                child: Text(
                                  _roomPresets[i].$1,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AtelierStyle.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        // Pet + City + Weather Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AtelierStyle.softCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '伴侣动物（可选）',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AtelierStyle.ink,
                          ),
                        ),
                        Text(
                          '开启后将作为空镜主角参与日常剧情',
                          style: TextStyle(
                            fontSize: 11,
                            color: AtelierStyle.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AtelierToggle(
                    value: _hasPet,
                    onChanged: (v) {
                      setState(() {
                        _hasPet = v;
                        _dirty++;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_hasPet) ...[
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickImage(false),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _customPetBytes != null
                                ? Image.memory(_customPetBytes!, fit: BoxFit.cover)
                                : (_remotePetUrl != null
                                    ? AppNetworkImage(
                                        url: _remotePetUrl!,
                                        fit: BoxFit.cover,
                                        fallback: Image.asset(_petAsset, fit: BoxFit.cover),
                                      )
                                    : Image.asset(_petAsset, fit: BoxFit.cover)),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                color: Colors.black.withValues(alpha: 0.55),
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: const Text(
                                  '换图',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '伴侣动物昵称',
                            style: TextStyle(
                              fontSize: 11,
                              color: AtelierStyle.muted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          TextField(
                            controller: _petCtrl,
                            onChanged: (_) => setState(() => _dirty++),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AtelierStyle.ink,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: AtelierStyle.box,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final p in _petPresets) ...[
                      GestureDetector(
                        onTap: () {
                          AppHaptics.l1();
                          setState(() {
                            _petSpecies = p.$1;
                            _petAsset = p.$2;
                            _customPetBytes = null;
                            _remotePetUrl = null;
                            _dirty++;
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _petAsset == p.$2 && _customPetBytes == null
                                ? AtelierStyle.ice
                                : AtelierStyle.box,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _petAsset == p.$2 && _customPetBytes == null
                                  ? AtelierStyle.skyMid
                                  : Colors.transparent,
                            ),
                          ),
                          child: Text(
                            p.$1,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AtelierStyle.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ] else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AtelierStyle.box,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '当前未饲养伴侣动物，可随时开启',
                    style: TextStyle(fontSize: 11.5, color: AtelierStyle.muted),
                  ),
                ),

              const SizedBox(height: 14),
              const Text(
                '常驻城市',
                style: TextStyle(fontSize: 11, color: AtelierStyle.muted),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _cityCtrl,
                onChanged: (_) => setState(() => _dirty++),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.ink,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: AtelierStyle.box,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '同步城市真实天气',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AtelierStyle.ink,
                          ),
                        ),
                        Text(
                          '$cityText当前 $weatherText',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AtelierStyle.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AtelierToggle(
                    width: 48,
                    height: 28,
                    value: _weatherSync,
                    onChanged: (v) {
                      setState(() {
                        _weatherSync = v;
                        _dirty++;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

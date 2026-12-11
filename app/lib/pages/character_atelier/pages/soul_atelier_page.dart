import 'package:flutter/material.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/soul_radar.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';

/// B1 · 人格灵魂编辑 — 1:1 port of `buildB1SoulHtml`.
class SoulAtelierPage extends StatefulWidget {
  const SoulAtelierPage({super.key, required this.vm});
  final CharacterStudioController vm;

  @override
  State<SoulAtelierPage> createState() => _SoulAtelierPageState();
}

class _SoulAtelierPageState extends State<SoulAtelierPage> {
  late String _archetype;
  late PersonalityAxes _axes;
  late List<String> _catchphrases;
  late TextEditingController _bioCtrl;
  final TextEditingController _cpCtrl = TextEditingController();
  List<PersonaArchetype> _archetypes = const [];
  String _sampleLine = '';
  int _dirtyCount = 0;
  bool _expanding = false;

  static const _fallbackArchetypes = [
    PersonaArchetype(
      id: 'relaxed_sarcastic',
      name: '松弛吐槽系',
      tagline: '嘴硬心软，生活细节吐槽精准',
      defaultAxes: PersonalityAxes(extroversion: 46, warmth: 68, chill: 84, humor: 78),
    ),
    PersonaArchetype(
      id: 'sunny_chatter',
      name: '元气碎碎念',
      tagline: '高能量分享欲，节奏轻快爱接梗',
      defaultAxes: PersonalityAxes(extroversion: 86, warmth: 84, chill: 62, humor: 74),
    ),
    PersonaArchetype(
      id: 'cool_deadpan',
      name: '冷面毒舌派',
      tagline: '冷静克制，言简意赅带点冷幽默',
      defaultAxes: PersonalityAxes(extroversion: 28, warmth: 42, chill: 76, humor: 72),
    ),
    PersonaArchetype(
      id: 'gentle_healer',
      name: '温柔治愈系',
      tagline: '细腻敏锐，善感暖心、语气温润',
      defaultAxes: PersonalityAxes(extroversion: 52, warmth: 92, chill: 74, humor: 38),
    ),
    PersonaArchetype(
      id: 'overthink_soft',
      name: '社恐内耗型',
      tagline: '轻微内耗但会自嘲，宅家安全感高',
      defaultAxes: PersonalityAxes(extroversion: 22, warmth: 74, chill: 44, humor: 68),
    ),
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.vm.activeCharacter;
    _archetype = c?.personaArchetype ?? 'relaxed_sarcastic';
    _axes = c?.personalityAxes ??
        const PersonalityAxes(extroversion: 46, warmth: 70, chill: 82, humor: 76);
    _catchphrases = List<String>.from(
      (c?.catchphrases ?? const <String>[]).isEmpty
          ? const ['讲真', '先躺五分钟', '算了问题不大']
          : c!.catchphrases,
    );
    _bioCtrl = TextEditingController(text: c?.bio ?? '');
    _sampleLine = atelierArchetypeFor(_archetype).sampleLine;
    _loadArchetypes();
  }

  Future<void> _loadArchetypes() async {
    try {
      final rows = await widget.vm.repository.listArchetypes();
      if (!mounted) return;
      setState(() {
        _archetypes = rows.isEmpty ? _fallbackArchetypes : rows;
      });
    } catch (_) {
      if (mounted) setState(() => _archetypes = _fallbackArchetypes);
    }
  }

  @override
  void dispose() {
    _bioCtrl.dispose();
    _cpCtrl.dispose();
    super.dispose();
  }

  void _markDirty() => setState(() => _dirtyCount++);

  Future<void> _expandBio() async {
    final c = widget.vm.activeCharacter;
    if (c == null || _expanding) return;
    AppHaptics.l2();
    setState(() => _expanding = true);
    try {
      final sug = await widget.vm.repository.suggestPersona(
        name: c.name,
        city: c.city,
        occupation: c.occupation,
        personaArchetype: _archetype,
        personalityAxes: _axes,
        inspiration: _bioCtrl.text.trim(),
      );
      if (!mounted) return;
      _bioCtrl.text = sug.bio;
      if (sug.catchphrases.isNotEmpty) {
        _catchphrases = List<String>.from(sug.catchphrases);
      }
      if (sug.auditionLine.isNotEmpty) {
        _sampleLine = sug.auditionLine;
      }
      _markDirty();
    } catch (_) {
      if (mounted) showMistToast(context, 'AI 扩写暂不可用，可手动编辑');
    } finally {
      if (mounted) setState(() => _expanding = false);
    }
  }

  Future<bool> _save() async {
    final arch = atelierArchetypeFor(_archetype);
    final ok = await widget.vm.updateProfile(
      CharacterProfilePatch(
        personaArchetype: _archetype,
        personalityAxes: _axes,
        bio: _bioCtrl.text.trim(),
        catchphrases: _catchphrases,
      ),
      summary: '人格灵魂调整（${arch.name}）',
    );
    if (!mounted) return false;
    if (ok == null) {
      showMistToast(context, '保存失败，请重试');
      return false;
    }
    showMistToast(context, '已保存并同步至连续性记忆');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final archList = _archetypes.isEmpty ? _fallbackArchetypes : _archetypes;
    return AtelierDetailScaffold(
      title: '人格灵魂编辑',
      dirtyCount: _dirtyCount,
      onSave: _save,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DraggableSoulCrystal(axes: _axes),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            '性格原型',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AtelierStyle.muted,
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(-20, 0),
          child: SizedBox(
            width: MediaQuery.sizeOf(context).width,
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
              itemCount: archList.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final a = archList[i];
                final sel = a.id == _archetype;
                final proto = atelierArchetypeFor(a.id);
                return GestureDetector(
                  onTap: () {
                    AppHaptics.l1();
                    setState(() {
                      _archetype = a.id;
                      _axes = a.defaultAxes;
                      _sampleLine = a.auditionTemplate.isNotEmpty
                          ? a.auditionTemplate
                          : proto.sampleLine;
                      _dirtyCount++;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: AtelierStyle.spring,
                    width: 136,
                    transform: Matrix4.translationValues(0, sel ? -4 : 0, 0),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: sel
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.white, Color(0xFFF0F8FF)],
                            )
                          : null,
                      color: sel ? null : Colors.white,
                      border: Border.all(
                        color: sel ? AtelierStyle.skyMid : AtelierStyle.line,
                        width: 1.5,
                      ),
                      boxShadow: sel
                          ? const [
                              BoxShadow(
                                color: Color(0x3D6EC0FF),
                                blurRadius: 24,
                                offset: Offset(0, 8),
                              ),
                            ]
                          : const [AtelierStyle.softShadow],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                proto.aura,
                                proto.aura.withValues(alpha: 0.16),
                              ],
                            ),
                          ),
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 16,
                            color: AtelierStyle.ink.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AtelierStyle.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          a.tagline,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AtelierStyle.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 4),

        // 四维性格坐标 card
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: AtelierStyle.softCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '四维性格坐标',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AtelierStyle.ink,
                ),
              ),
              const SizedBox(height: 12),
              _axisRow('表达外向度', '内敛慢热', '话痨外放', _axes.extroversion, (v) {
                _axes = _axes.copyWith(extroversion: v);
                _markDirty();
              }),
              _axisRow('情绪温度', '冷面毒舌', '柔软治愈', _axes.warmth, (v) {
                _axes = _axes.copyWith(warmth: v);
                _markDirty();
              }),
              _axisRow('生活松弛度', '精致自律', '随性松弛', _axes.chill, (v) {
                _axes = _axes.copyWith(chill: v);
                _markDirty();
              }),
              _axisRow('幽默自嘲感', '认真记录', '吐槽玩梗', _axes.humor, (v) {
                _axes = _axes.copyWith(humor: v);
                _markDirty();
              }),
            ],
          ),
        ),

        // 口癖胶囊 card
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: AtelierStyle.softCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '口癖胶囊',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AtelierStyle.ink,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final cp in _catchphrases)
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 5, 8, 5),
                      decoration: BoxDecoration(
                        color: AtelierStyle.ice,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '「$cp」',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AtelierStyle.azure,
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () {
                              AppHaptics.l1();
                              setState(() {
                                _catchphrases.remove(cp);
                                _dirtyCount++;
                              });
                            },
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: AtelierStyle.azure.withValues(alpha: 0.7),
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
                  Expanded(
                    child: TextField(
                      controller: _cpCtrl,
                      onSubmitted: (_) => _addCatchphrase(),
                      style: const TextStyle(fontSize: 12.5, color: AtelierStyle.ink),
                      decoration: InputDecoration(
                        hintText: '输入新口癖，回车添加',
                        hintStyle: const TextStyle(fontSize: 12, color: AtelierStyle.faint),
                        isDense: true,
                        filled: true,
                        fillColor: AtelierStyle.box,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _addCatchphrase,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AtelierStyle.ink,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '添加',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 人物小传 (Bio) card
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: AtelierStyle.softCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '人物小传 (Bio)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AtelierStyle.ink,
                    ),
                  ),
                  GestureDetector(
                    onTap: _expanding ? null : _expandBio,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AtelierStyle.ice,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _expanding ? '扩写中…' : '✦ AI 扩写',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AtelierStyle.azure,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bioCtrl,
                maxLines: 3,
                onChanged: (_) => _markDirty(),
                style: const TextStyle(fontSize: 12.5, color: AtelierStyle.ink),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AtelierStyle.box,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),

        // 实时台词预览 card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AtelierStyle.ice,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFCBE7FF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '实时台词预览 · 她会这样说：',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AtelierStyle.azure,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '「$_sampleLine」',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AtelierStyle.obsidian,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _addCatchphrase() {
    final val = _cpCtrl.text.trim();
    if (val.isEmpty) return;
    AppHaptics.l1();
    setState(() {
      if (!_catchphrases.contains(val)) {
        _catchphrases.add(val);
      }
      _cpCtrl.clear();
      _dirtyCount++;
    });
  }

  Widget _axisRow(
    String label,
    String left,
    String right,
    int value,
    ValueChanged<int> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.ink,
                ),
              ),
              Text(
                '$value',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: AtelierStyle.azure,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          PlasmaSlider(
            value: value.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (v) {
              final next = v.round();
              if (next ~/ 10 != value ~/ 10) AppHaptics.l1();
              onChanged(next);
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(left, style: const TextStyle(fontSize: 10, color: AtelierStyle.faint)),
              Text(right, style: const TextStyle(fontSize: 10, color: AtelierStyle.faint)),
            ],
          ),
        ],
      ),
    );
  }
}

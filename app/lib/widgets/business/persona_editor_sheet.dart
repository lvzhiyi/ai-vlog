import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';

Future<void> showPersonaEditorSheet(
  BuildContext context, {
  required CharacterStudioController vm,
}) => showMorphingSheet<void>(
  context,
  title: '编辑角色性格与 IP 灵魂',
  builder: (_, _) => _PersonaEditorBody(vm: vm),
);

class _PersonaEditorBody extends StatefulWidget {
  const _PersonaEditorBody({required this.vm});
  final CharacterStudioController vm;

  @override
  State<_PersonaEditorBody> createState() => _PersonaEditorBodyState();
}

class _PersonaEditorBodyState extends State<_PersonaEditorBody> {
  List<PersonaArchetype> _archetypes = const [];
  late String _archetypeId;
  late PersonalityAxes _axes;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _traitsCtrl;
  late final TextEditingController _phrasesCtrl;
  late final TextEditingController _toneCtrl;
  late final TextEditingController _appearanceCtrl;
  late final TextEditingController _inspirationCtrl;

  bool _suggesting = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.vm.activeCharacter;
    _archetypeId = c?.personaArchetype ?? 'relaxed_sarcastic';
    _axes = c?.personalityAxes ?? const PersonalityAxes();
    _bioCtrl = TextEditingController(text: c?.bio ?? '');
    _traitsCtrl = TextEditingController(
      text: (c?.personalityTraits ?? const []).join('，'),
    );
    _phrasesCtrl = TextEditingController(
      text: (c?.catchphrases ?? const []).join('，'),
    );
    _toneCtrl = TextEditingController(text: c?.toneStyle ?? '');
    _appearanceCtrl = TextEditingController(
      text: c?.appearancePromptTag ?? '',
    );
    _inspirationCtrl = TextEditingController();
    _loadArchetypes();
  }

  @override
  void dispose() {
    _bioCtrl.dispose();
    _traitsCtrl.dispose();
    _phrasesCtrl.dispose();
    _toneCtrl.dispose();
    _appearanceCtrl.dispose();
    _inspirationCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadArchetypes() async {
    try {
      final list = await widget.vm.repository.listArchetypes();
      if (mounted) setState(() => _archetypes = list);
    } catch (_) {}
  }

  Future<void> _aiExpand() async {
    final c = widget.vm.activeCharacter;
    if (c == null || _suggesting) return;
    setState(() => _suggesting = true);
    try {
      final sug = await widget.vm.repository.suggestPersona(
        name: c.name,
        city: c.city,
        occupation: c.occupation.isEmpty ? '自由创作者' : c.occupation,
        personaArchetype: _archetypeId,
        personalityAxes: _axes,
        inspiration: _inspirationCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _axes = sug.personalityAxes;
        _bioCtrl.text = sug.bio;
        _traitsCtrl.text = sug.personalityTraits.join('，');
        _phrasesCtrl.text = sug.catchphrases.join('，');
        _toneCtrl.text = sug.toneStyle;
        if (_appearanceCtrl.text.trim().isEmpty) {
          _appearanceCtrl.text = sug.appearancePromptTag;
        }
      });
      AppHaptics.l2();
      showMistToast(context, '已生成新一版性格与口癖提案');
    } catch (e) {
      if (mounted) showMistToast(context, 'AI 扩写失败：$e');
    } finally {
      if (mounted) setState(() => _suggesting = false);
    }
  }

  List<String> _splitTags(String raw) => raw
      .split(RegExp(r'[，,、\n]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final updated = await widget.vm.updateProfile(
        CharacterProfilePatch(
          personaArchetype: _archetypeId,
          personalityAxes: _axes,
          bio: _bioCtrl.text.trim(),
          personalityTraits: _splitTags(_traitsCtrl.text),
          catchphrases: _splitTags(_phrasesCtrl.text),
          toneStyle: _toneCtrl.text.trim(),
          appearancePromptTag: _appearanceCtrl.text.trim(),
        ),
      );
      if (!mounted) return;
      if (updated != null) {
        AppHaptics.l3();
        showMistToast(context, '已更新角色性格与 IP 档案');
        Navigator.pop(context);
      } else {
        showMistToast(context, widget.vm.errorMessage ?? '保存失败');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_archetypes.isNotEmpty) ...[
              const Text(
                '性格原型',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTokens.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final arch in _archetypes)
                    ChoiceChip(
                      label: Text(
                        arch.name,
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: _archetypeId == arch.id,
                      onSelected: (_) {
                        AppHaptics.l1();
                        setState(() {
                          _archetypeId = arch.id;
                          _axes = arch.defaultAxes;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            _AxisBar(
              label: '表达外向度',
              left: '慢热独白',
              right: '话痨外放',
              value: _axes.extroversion,
              onChanged: (v) =>
                  setState(() => _axes = _axes.copyWith(extroversion: v)),
            ),
            _AxisBar(
              label: '情绪温度',
              left: '冷面毒舌',
              right: '柔软治愈',
              value: _axes.warmth,
              onChanged: (v) =>
                  setState(() => _axes = _axes.copyWith(warmth: v)),
            ),
            _AxisBar(
              label: '生活松弛度',
              left: '认真自律',
              right: '松弛随性',
              value: _axes.chill,
              onChanged: (v) =>
                  setState(() => _axes = _axes.copyWith(chill: v)),
            ),
            _AxisBar(
              label: '幽默吐槽感',
              left: '平实记录',
              right: '自嘲玩梗',
              value: _axes.humor,
              onChanged: (v) =>
                  setState(() => _axes = _axes.copyWith(humor: v)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _inspirationCtrl,
                    decoration: const InputDecoration(
                      labelText: '灵感关键词（可选）',
                      hintText: '如：爱熬夜画图但总想早睡',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _suggesting ? null : _aiExpand,
                  icon: const Icon(LucideIcons.sparkles, size: 15),
                  label: Text(_suggesting ? '润色中…' : 'AI 扩写'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _bioCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: '一句话 IP 小传'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _traitsCtrl,
              decoration: const InputDecoration(
                labelText: '性格特质（逗号分隔）',
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _phrasesCtrl,
              decoration: const InputDecoration(
                labelText: '专属口癖（逗号分隔）',
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _toneCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: '说话腔调与镜头感'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _appearanceCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: '外貌与穿搭关键词'),
            ),
            const SizedBox(height: 14),
            TactileButton(
              label: _saving ? '保存中…' : '保存角色灵魂设定',
              icon: LucideIcons.check,
              dark: true,
              onTap: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _AxisBar extends StatelessWidget {
  const _AxisBar({
    required this.label,
    required this.left,
    required this.right,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String left;
  final String right;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Text(
            '$left · $value · $right',
            style: const TextStyle(fontSize: 11, color: AppTokens.muted),
          ),
        ],
      ),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 3,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
        ),
        child: Slider(
          value: value.toDouble().clamp(0, 100),
          min: 0,
          max: 100,
          activeColor: AppTokens.azure,
          inactiveColor: AppTokens.ice,
          onChanged: (v) => onChanged(v.round()),
        ),
      ),
    ],
  );
}

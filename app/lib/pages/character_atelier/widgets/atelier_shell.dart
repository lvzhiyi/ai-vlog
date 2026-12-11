import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';

/// Hi-fi tokens lifted 1:1 from `docs/prototype/character/atelier.css`.
abstract final class AtelierStyle {
  static const ink = Color(0xFF111318);
  static const muted = Color(0xFF6B7280);
  static const faint = Color(0xFF9CA3AF);
  static const line = Color(0xFFEDF1F6);
  static const box = Color(0xFFF4F7FB);
  static const dial = Color(0xFFEFF3F8);
  static const ice = Color(0xFFE8F4FF);
  static const azure = Color(0xFF1E74D2);
  static const sky = Color(0xFF8FD2FF);
  static const skyMid = Color(0xFF6EC0FF);
  static const plasma = Color(0xFF2B8FFF);
  static const obsidian = Color(0xFF0D1520);
  static const mint = Color(0xFF34D399);
  static const disabledBg = Color(0xFFE6ECF3);

  static const spring = Cubic(0.22, 1.15, 0.36, 1);
  static const easeOut = Cubic(0.16, 1, 0.3, 1);

  static const softShadow = BoxShadow(
    color: Color(0x0B0F1C2E),
    blurRadius: 20,
    offset: Offset(0, 4),
  );

  /// `.soft-card`
  static BoxDecoration softCard({Color color = Colors.white, double radius = 24}) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [softShadow],
      );

  /// `.atelier-page.is-dark`
  static const darkPageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0D0F13), Color(0xFF16181E), Color(0xFF252B35)],
    stops: [0, 0.48, 1],
  );

  /// `.plasma-cta-blue`
  static const ctaBlue = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF92D4FF), Color(0xFF6DC0FF)],
  );
}

/// Full-screen B-page shell (`#atelier-page`): 36px round back button,
/// centered 16px title, staggered scroll body, and the `保存修改` footer that
/// turns into `保存 · 已调整 N 项` once something is dirty.
class AtelierDetailScaffold extends StatefulWidget {
  const AtelierDetailScaffold({
    super.key,
    required this.title,
    required this.children,
    this.dark = false,
    this.glassHeader = false,
    this.dirtyCount = 0,
    this.onSave,
    this.showFooter = true,
    this.scrollPadding = const EdgeInsets.fromLTRB(20, 6, 20, 28),
  });

  final String title;
  final List<Widget> children;
  final bool dark;
  final bool glassHeader;
  final int dirtyCount;
  final Future<bool> Function()? onSave;
  final bool showFooter;
  final EdgeInsets scrollPadding;

  @override
  State<AtelierDetailScaffold> createState() => _AtelierDetailScaffoldState();
}

class _AtelierDetailScaffoldState extends State<AtelierDetailScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _stagger = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 920),
  );
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _stagger.value = 1;
    } else if (!_stagger.isAnimating && _stagger.value == 0) {
      _stagger.forward();
    }
  }

  @override
  void dispose() {
    _stagger.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || widget.dirtyCount == 0 || widget.onSave == null) return;
    setState(() => _saving = true);
    final ok = await widget.onSave!();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      AppHaptics.l3();
      Navigator.of(context).maybePop(true);
    }
  }

  Widget _staggered(int i, Widget child) {
    final start = (0.08 * (i + 1)).clamp(0.0, 0.5);
    final anim = CurvedAnimation(
      parent: _stagger,
      curve: Interval(start, (start + 0.46).clamp(0.0, 1.0), curve: AtelierStyle.easeOut),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (_, c) => Opacity(
        opacity: anim.value,
        child: Transform.translate(offset: Offset(0, 10 * (1 - anim.value)), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final dark = widget.dark;
    final fg = dark ? Colors.white : AtelierStyle.ink;
    final dirty = widget.dirtyCount > 0;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(20, pad.top + 10, 20, 12),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: '返回',
            child: GestureDetector(
              onTap: () {
                AppHaptics.l1();
                Navigator.of(context).maybePop(false);
              },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dark ? Colors.white.withValues(alpha: 0.15) : Colors.white,
                  boxShadow: dark
                      ? null
                      : const [
                          BoxShadow(color: Color(0x0F0F1C2E), blurRadius: 3, offset: Offset(0, 1)),
                        ],
                ),
                child: Icon(Icons.chevron_left_rounded, size: 22, color: fg),
              ),
            ),
          ),
          Expanded(
            child: Text(
              widget.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.2,
                color: fg,
              ),
            ),
          ),
          const SizedBox(width: 36),
        ],
      ),
    );
    final headerHeight = pad.top + 10 + 36 + 12;
    final list = ListView(
      padding: widget.scrollPadding.copyWith(
        top: widget.scrollPadding.top + (widget.glassHeader ? headerHeight : 0),
      ),
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _staggered(i, widget.children[i]),
      ],
    );

    final body = Column(
      children: [
        if (!widget.glassHeader) header,
        Expanded(
          child: widget.glassHeader
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    list,
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: AmbientGlassBar(
                        top: true,
                        height: headerHeight,
                        surfaceColor: dark ? const Color(0xFF0D0F13) : AppTokens.canvas,
                        child: header,
                      ),
                    ),
                  ],
                )
              : list,
        ),
        if (widget.showFooter)
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + pad.bottom),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: dark
                    ? const [Color(0xFF1A1E26), Color(0xFF1A1E26), Color(0x001A1E26)]
                    : const [AppTokens.canvas, AppTokens.canvas, Color(0x00F5F7FA)],
                stops: const [0, 0.72, 1],
              ),
            ),
            child: GestureDetector(
              onTap: dirty ? _save : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: dirty
                      ? (dark ? Colors.white : AtelierStyle.ink)
                      : (dark ? Colors.white.withValues(alpha: 0.1) : AtelierStyle.disabledBg),
                  boxShadow: dirty
                      ? const [BoxShadow(color: Color(0x24111318), blurRadius: 18, offset: Offset(0, 6))]
                      : null,
                ),
                child: _saving
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: dark ? AtelierStyle.ink : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '保存中…',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: dark ? AtelierStyle.ink : Colors.white,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        dirty ? '保存 · 已调整 ${widget.dirtyCount} 项' : '保存修改',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: dirty
                              ? (dark ? AtelierStyle.ink : Colors.white)
                              : (dark ? Colors.white38 : AtelierStyle.faint),
                        ),
                      ),
              ),
            ),
          ),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: dark ? const Color(0xFF0D0F13) : AppTokens.canvas,
        body: dark
            ? DecoratedBox(
                decoration: const BoxDecoration(gradient: AtelierStyle.darkPageGradient),
                child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: body),
              )
            : body,
      ),
    );
  }
}

/// FLIP-like morph push: page grows out of the tapped card (clip-path inset).
Future<T?> pushAtelierPage<T>(BuildContext context, WidgetBuilder builder, {Rect? from}) {
  final size = MediaQuery.sizeOf(context);
  final origin = from ??
      Rect.fromLTRB(size.width * 0.15, size.height * 0.35, size.width * 0.85, size.height * 0.65);
  return Navigator.of(context).push<T>(
    PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (ctx, _, _) => builder(ctx),
      transitionsBuilder: (ctx, anim, _, child) {
        final t = CurvedAnimation(parent: anim, curve: const Cubic(0.22, 1, 0.36, 1));
        return AnimatedBuilder(
          animation: t,
          builder: (_, c) {
            final full = Offset.zero & MediaQuery.sizeOf(ctx);
            final rect = Rect.lerp(origin, full, t.value)!;
            return Opacity(
              opacity: (anim.value / 0.46).clamp(0.0, 1.0),
              child: ClipRRect(
                clipper: _RectClipper(rect),
                borderRadius: BorderRadius.circular(24 * (1 - t.value)),
                child: c,
              ),
            );
          },
          child: child,
        );
      },
    ),
  );
}

class _RectClipper extends CustomClipper<RRect> {
  _RectClipper(this.rect);
  final Rect rect;
  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(rect, Radius.zero);
  @override
  bool shouldReclip(_RectClipper old) => old.rect != rect;
}

/// Prototype `VOICES` catalog (8 cloud presets) with archetype recommendations.
class AtelierVoicePreset {
  const AtelierVoicePreset(this.id, this.desc, this.tone, this.rec);
  final String id;
  final String desc;
  final double tone;
  final List<String> rec;
}

const atelierVoices = <AtelierVoicePreset>[
  AtelierVoicePreset('Vivian', '松弛御姐', 370, ['relaxed_sarcastic', 'cool_deadpan']),
  AtelierVoicePreset('Lin', '元气邻家', 440, ['sunny_chatter']),
  AtelierVoicePreset('Su', '清冷知性', 340, ['cool_deadpan']),
  AtelierVoicePreset('Nuan', '温柔气泡', 410, ['gentle_healer', 'overthink_soft']),
  AtelierVoicePreset('Mo', '酷飒中性', 320, ['cool_deadpan', 'relaxed_sarcastic']),
  AtelierVoicePreset('Kai', '阳光少年', 295, ['sunny_chatter']),
  AtelierVoicePreset('Chen', '低沉磁性', 245, ['cool_deadpan', 'relaxed_sarcastic']),
  AtelierVoicePreset('Jie', '慵懒青年', 270, ['overthink_soft', 'gentle_healer']),
];

AtelierVoicePreset atelierVoiceFor(String id) =>
    atelierVoices.firstWhere((v) => v.id == id, orElse: () => atelierVoices.first);

enum AtelierMark {
  daily(LucideIcons.leaf, Color(0xFF356957), Color(0xFFDEF0E5)),
  happy(LucideIcons.sun, Color(0xFF985419), Color(0xFFFFE9CF)),
  annoyed(LucideIcons.ellipsis, Color(0xFF695180), Color(0xFFEBE3F3)),
  tired(LucideIcons.cloudMoon, Color(0xFF436580), Color(0xFFDFEBF6)),
  pet(LucideIcons.pawPrint, Color(0xFF946144), Color(0xFFF6E6DA)),
  outfit(LucideIcons.shirt, Color(0xFF74618D), Color(0xFFEFE8F6)),
  room(LucideIcons.house, Color(0xFF447668), Color(0xFFE0EEE8)),
  dialogue(LucideIcons.messageCircle, Color(0xFF456887), Color(0xFFE1EDF8));

  const AtelierMark(this.icon, this.ink, this.fill);
  final IconData icon;
  final Color ink;
  final Color fill;

  Widget badge({double size = 19}) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(size * .36)),
    alignment: Alignment.center,
    child: Icon(icon, size: size * .72, color: ink),
  );
}

class AtelierMarkLabel extends StatelessWidget {
  const AtelierMarkLabel(this.mark, this.label, {super.key, required this.style});
  final AtelierMark mark;
  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      mark.badge(),
      const SizedBox(width: 5),
      Flexible(child: Text(label, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ],
  );
}

class AtelierMood {
  const AtelierMood(this.key, this.label, this.mark, this.sampleTag, this.mist);
  final String key;
  final String label;
  final AtelierMark mark;
  final String sampleTag;
  final Color mist;
  String get short => label.substring(0, 2);
}

const atelierMoods = <AtelierMood>[
  AtelierMood('neutral', '日常松弛', AtelierMark.daily, '自然微暖光', Color(0x708ACCFF)),
  AtelierMood('happy', '开心笑场', AtelierMark.happy, '暖杏晴朗光', Color(0x75FFCE98)),
  AtelierMood('annoyed', '无语吐槽', AtelierMark.annoyed, '冷灰高反差', Color(0x70BAB2EC)),
  AtelierMood('sad', '疲惫委屈', AtelierMark.tired, '低饱和雾蓝', Color(0x758EB2E0)),
];

/// Prototype `ARCHETYPES`.
class AtelierArchetype {
  const AtelierArchetype(this.id, this.name, this.tagline, this.sampleLine, this.aura);
  final String id;
  final String name;
  final String tagline;
  final String sampleLine;
  final Color aura;
}

const atelierArchetypes = <AtelierArchetype>[
  AtelierArchetype('relaxed_sarcastic', '松弛吐槽系', '嘴硬心软，生活细节吐槽精准',
      '讲真，先把热汤喝完再说，天大的事也得等我先躺五分钟。', Color(0xFF8FD2FF)),
  AtelierArchetype('sunny_chatter', '元气碎碎念', '高能量分享欲，节奏轻快爱接梗',
      '哇塞你们绝对想不到我刚刚在楼下撞见了什么！快听我三分钟讲完！', Color(0xFFFDD28A)),
  AtelierArchetype('cool_deadpan', '冷面毒舌派', '冷静克制，言简意赅带点冷幽默',
      '今天降温五度。我穿了三层，依然觉得甲方脑子比天气更冷。', Color(0xFFA4D4F8)),
  AtelierArchetype('gentle_healer', '温柔治愈系', '细腻敏锐，善感暖心、语气温润',
      '雨声落在窗台上的时候，泡一杯热茶，感觉今天所有的疲惫都被接住了。', Color(0xFFA7F3D0)),
  AtelierArchetype('overthink_soft', '社恐内耗型', '轻微内耗但会自嘲，宅家安全感高',
      '刚刚电梯里跟邻居对视了半秒，我现在在想刚才有没有笑得太奇怪……', Color(0xFFC4B5FD)),
];

AtelierArchetype atelierArchetypeFor(String id) =>
    atelierArchetypes.firstWhere((a) => a.id == id, orElse: () => atelierArchetypes.first);

/// CSS `filter` grades from `.expr-grade-*` as color matrices + transforms.
ColorFilter atelierGradeFilter(String mood) {
  List<double> m(double sat, double bri, double con, double hue, double sepia) {
    // saturate
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    var mat = <double>[
      lr + (1 - lr) * sat, lg - lg * sat, lb - lb * sat, 0, 0,
      lr - lr * sat, lg + (1 - lg) * sat, lb - lb * sat, 0, 0,
      lr - lr * sat, lg - lg * sat, lb + (1 - lb) * sat, 0, 0,
      0, 0, 0, 1, 0,
    ];
    List<double> mul(List<double> a, List<double> b) {
      final out = List<double>.filled(20, 0);
      for (var r = 0; r < 4; r++) {
        for (var c = 0; c < 5; c++) {
          var v = c == 4 ? a[r * 5 + 4] : 0.0;
          for (var k = 0; k < 4; k++) {
            v += a[r * 5 + k] * b[k * 5 + c];
          }
          out[r * 5 + c] = v;
        }
      }
      return out;
    }

    if (hue != 0) {
      final a = hue * 3.1415926535 / 180;
      final cosA = _cos(a), sinA = _sin(a);
      mat = mul([
        0.213 + cosA * 0.787 - sinA * 0.213, 0.715 - cosA * 0.715 - sinA * 0.715, 0.072 - cosA * 0.072 + sinA * 0.928, 0, 0,
        0.213 - cosA * 0.213 + sinA * 0.143, 0.715 + cosA * 0.285 + sinA * 0.140, 0.072 - cosA * 0.072 - sinA * 0.283, 0, 0,
        0.213 - cosA * 0.213 - sinA * 0.787, 0.715 - cosA * 0.715 + sinA * 0.715, 0.072 + cosA * 0.928 + sinA * 0.072, 0, 0,
        0, 0, 0, 1, 0,
      ], mat);
    }
    if (sepia != 0) {
      final s = sepia;
      mat = mul([
        1 - 0.607 * s, 0.769 * s, 0.189 * s, 0, 0,
        0.349 * s, 1 - 0.314 * s, 0.168 * s, 0, 0,
        0.272 * s, 0.534 * s, 1 - 0.869 * s, 0, 0,
        0, 0, 0, 1, 0,
      ], mat);
    }
    final off = (0.5 - 0.5 * con) * 255;
    mat = mul([
      bri * con, 0, 0, 0, off,
      0, bri * con, 0, 0, off,
      0, 0, bri * con, 0, off,
      0, 0, 0, 1, 0,
    ], mat);
    return mat;
  }

  return ColorFilter.matrix(switch (mood) {
    'happy' => m(1.18, 1.08, 1.03, 0, 0.08),
    'annoyed' => m(0.76, 0.95, 1.14, -10, 0),
    'sad' => m(0.68, 0.90, 0.96, 8, 0),
    _ => m(1, 1, 1, 0, 0),
  });
}

double _cos(double x) => math.cos(x);
double _sin(double x) => math.sin(x);

Matrix4 atelierGradeTransform(String mood) => switch (mood) {
      'happy' => Matrix4.translationValues(0, -2, 0)..scaleByDouble(1.05, 1.05, 1, 1),
      'annoyed' => Matrix4.translationValues(3, 0, 0)..scaleByDouble(1.08, 1.08, 1, 1),
      'sad' => Matrix4.translationValues(0, 3, 0)..scaleByDouble(1.03, 1.03, 1, 1),
      _ => Matrix4.diagonal3Values(1.01, 1.01, 1),
    };

/// Port of `renderPortraitContent(ch, moodKey)`: expression sheet → avatar →
/// silhouette card (gradient + 96px frosted initial + "city · job" pill).
class AtelierPortrait extends StatelessWidget {
  const AtelierPortrait({
    super.key,
    required this.name,
    required this.mood,
    this.imageUrl,
    this.city = '',
    this.job = '',
    this.colorIndex = 0,
    this.compact = false,
  });

  factory AtelierPortrait.of(CharacterDetail c, String mood, {int colorIndex = 0, bool compact = false}) {
    final expr = c.expressionForKey(mood)?.imageUrl ?? c.expressionForKey('neutral')?.imageUrl;
    final url = (expr != null && expr.trim().isNotEmpty) ? expr : c.avatarUrl;
    return AtelierPortrait(
      name: c.name,
      mood: mood,
      imageUrl: url,
      city: c.city,
      job: c.occupation,
      colorIndex: colorIndex,
      compact: compact,
    );
  }

  final String name;
  final String mood;
  final String? imageUrl;
  final String city;
  final String job;
  final int colorIndex;
  final bool compact;

  static const _bgs = [
    [Color(0xFFEAF4FF), Color(0xFFCFE7FF), Color(0xFF9BD2FF)],
    [Color(0xFFE2F0FF), Color(0xFFB8DCFA), Color(0xFF7EB8EB)],
    [Color(0xFFE3F7F0), Color(0xFFBCEAD9), Color(0xFF85CEB5)],
  ];

  Widget _silhouette() {
    final bg = _bgs[colorIndex % _bgs.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-0.6, -1),
          end: const Alignment(0.6, 1),
          colors: bg,
          stops: const [0, 0.52, 1],
        ),
      ),
      child: compact
          ? Center(
              child: Text(
                name.characters.take(1).toString(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AtelierStyle.ink),
              ),
            )
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.55),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
                      boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 14, offset: Offset(0, 6))],
                    ),
                    child: Text(
                      name.characters.take(1).toString(),
                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: AtelierStyle.ink),
                    ),
                  ),
                  if (city.isNotEmpty || job.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 156),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        [city, job].where((e) => e.isNotEmpty).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AtelierStyle.ink),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    Widget img;
    if (url != null && url.trim().isNotEmpty) {
      img = AppNetworkImage(url: url, fit: BoxFit.cover, fallback: _fallbackAsset());
    } else {
      img = _fallbackAsset();
    }
    return ClipRect(
      child: ColorFiltered(
        colorFilter: atelierGradeFilter(mood),
        child: Transform(
          alignment: Alignment.center,
          transform: atelierGradeTransform(mood),
          child: SizedBox.expand(child: img),
        ),
      ),
    );
  }

  Widget _fallbackAsset() => name == '林小夏'
      ? Image.asset('assets/prototype/linxiaoxia.jpg', fit: BoxFit.cover)
      : _silhouette();
}

/// iOS-style toggle used in B5 / C5 (`w-[46px] h-[26px]`).
class AtelierToggle extends StatelessWidget {
  const AtelierToggle({super.key, required this.value, required this.onChanged, this.width = 46, this.height = 26});
  final bool value;
  final ValueChanged<bool> onChanged;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final knob = height - 4;
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () {
          AppHaptics.l1();
          onChanged(!value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: width,
          height: height,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: value ? AtelierStyle.skyMid : const Color(0xFFDCE2EA),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: AtelierStyle.spring,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: knob,
              height: knob,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 3, offset: Offset(0, 1))],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `.plasma-slider`: 6px track filled with #8FD2FF, 20px white thumb with ink ring.
class PlasmaSlider extends StatelessWidget {
  const PlasmaSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
  });
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 6,
        activeTrackColor: AtelierStyle.sky,
        inactiveTrackColor: AtelierStyle.disabledBg,
        thumbColor: Colors.white,
        overlayShape: SliderComponentShape.noOverlay,
        thumbShape: const _PlasmaThumb(),
        trackShape: const RoundedRectSliderTrackShape(),
        showValueIndicator: ShowValueIndicator.never,
      ),
      child: SizedBox(
        height: 24,
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _PlasmaThumb extends SliderComponentShape {
  const _PlasmaThumb();
  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 20);

  @override
  void paint(PaintingContext context, Offset center,
      {required Animation<double> activationAnimation,
      required Animation<double> enableAnimation,
      required bool isDiscrete,
      required TextPainter labelPainter,
      required RenderBox parentBox,
      required SliderThemeData sliderTheme,
      required TextDirection textDirection,
      required double value,
      required double textScaleFactor,
      required Size sizeWithOverflow}) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center.translate(0, 3),
      10,
      Paint()
        ..color = const Color(0x2E0F1C2E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(center, 10, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AtelierStyle.ink,
    );
  }
}

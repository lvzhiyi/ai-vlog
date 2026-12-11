part of '../view.dart';

String _loopStatus(OpenLoopItem loop, int today) => switch (loop.status) {
  'resolved' => '已完成',
  'expired' => '已过期',
  'active' when loop.dueDayHint == today => '预计今日',
  'active' => '进行中',
  _ => loop.status,
};

class _LoopDeck extends StatefulWidget {
  const _LoopDeck({super.key, required this.character, required this.entries});
  final CharacterDetail character;
  final List<DiaryEntry> entries;
  @override
  State<_LoopDeck> createState() => _LoopDeckState();
}

class _LoopDeckState extends State<_LoopDeck> with TickerProviderStateMixin {
  List<OpenLoopItem> _loops = [];
  int _index = 0;
  double _dragX = 0;
  bool _dragging = false;

  late final AnimationController _snapCtrl = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _exitCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  OpenLoopItem? _exitingLoop;
  double _exitStartX = 0;
  double _exitTargetX = 0;
  double _exitFromPromote = 0;
  double _deckWidth = 320;
  double _cardWidth = 228;

  @override
  void initState() {
    super.initState();
    _readLoops();
    _snapCtrl.addListener(() {
      if (!_dragging) {
        _dragX = _snapCtrl.value;
      }
    });
    _exitCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _exitingLoop = null);
      }
    });
  }

  @override
  void dispose() {
    _snapCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_LoopDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.character != widget.character) _readLoops();
  }

  void _readLoops() {
    final focused = _loops.isEmpty ? null : _loops[_index].loopId;
    _loops = List.of(widget.character.openLoops)
      ..sort((a, b) => b.createdDay.compareTo(a.createdDay));
    _index = _loops.isEmpty
        ? 0
        : math.max(0, _loops.indexWhere((l) => l.loopId == focused));
    _exitingLoop = null;
    _dragX = 0;
    _dragging = false;
  }

  void _springBack(double velocity) {
    setState(() => _dragging = false);
    if (_dragX.abs() < 0.5 && velocity.abs() < 20) {
      setState(() => _dragX = 0);
      return;
    }
    _snapCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 360, damping: 25),
        _dragX,
        0,
        velocity,
      ),
    );
  }

  void _commitSwipe({
    required int step,
    required double dir,
    double velocity = 0,
  }) {
    if (_loops.length < 2 || step == 0) {
      _springBack(velocity);
      return;
    }
    AppHaptics.l1();
    if (_snapCtrl.isAnimating) _snapCtrl.stop();
    if (_exitCtrl.isAnimating) _exitCtrl.stop();

    final dragProgress = (_dragX.abs() / (_cardWidth * 0.8)).clamp(0.0, 1.0);
    _exitingLoop = _loops[_index];
    _exitStartX = _dragX;
    _exitTargetX = dir * (_deckWidth + _cardWidth * 0.45);
    _exitFromPromote = dragProgress;

    setState(() {
      _index = (_index + step) % _loops.length;
      _dragX = 0;
      _dragging = false;
    });

    final ms = (290 - (velocity.abs() / 30).clamp(0, 80)).round();
    _exitCtrl.duration = Duration(milliseconds: ms);
    _exitCtrl.forward(from: 0);
  }

  void _showProgress() {
    final ordered = [..._loops.skip(_index), ..._loops.take(_index)];
    final today = widget.character.currentDayIndex;
    final history = widget.entries;
    showMorphingSheet<void>(
      context,
      title: '待续生活线索',
      builder: (context, drill) => Column(
        children: [
          const CircleAvatar(
            backgroundColor: AppTokens.ice,
            child: Icon(LucideIcons.clock, color: AppTokens.azure),
          ),
          const SizedBox(height: 8),
          const Text(
            '轻点线索，查看跨天进展',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          const SizedBox(height: 14),
          Material(
            color: const Color(0xfff4f7fb),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final loop in ordered)
                  ListTile(
                    title: Text(loop.title),
                    subtitle: Text(
                      'Day ${loop.createdDay} · ${_loopStatus(loop, today)}',
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => drill(
                      '线索进展',
                      (_) => _LoopHistory(
                        loop: loop,
                        today: today,
                        entries: history,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loops.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Text(
          '暂无待续线索。生活中的新进展会记录在这里。',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted),
        ),
      );
    }
    final today = widget.character.currentDayIndex;
    final count = math.min(6, _loops.length);
    final firstDot = (_index - 2).clamp(0, _loops.length - count);
    final height = math.max(
      204.0,
      120 + MediaQuery.textScalerOf(context).scale(84),
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffeaeff5), AppTokens.canvas],
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: height + 36,
            child: LayoutBuilder(
              builder: (context, box) {
                final width = math.min(228.0, box.maxWidth * .70);
                _deckWidth = box.maxWidth;
                _cardWidth = width;
                final left =
                    (box.maxWidth - width) / 2 - (_loops.length == 1 ? 0 : 12);
                final spread = math.min(26.0, box.maxWidth * .07);
                final maxDepth = math.min(2, _loops.length - 1);

                return AnimatedBuilder(
                  animation: Listenable.merge([_snapCtrl, _exitCtrl]),
                  builder: (context, _) {
                    final dragProgress =
                        (_dragX.abs() / (width * 0.8)).clamp(0.0, 1.0);
                    final exitT = Curves.easeOutCubic.transform(_exitCtrl.value);
                    final exiting = _exitingLoop;

                    return Stack(
                      children: [
                        for (int depth = maxDepth; depth >= 0; depth--)
                          Builder(
                            builder: (_) {
                              final loop =
                                  _loops[(_index + depth) % _loops.length];
                              final status = _loopStatus(loop, today);

                              final double effectiveDepth;
                              if (exiting != null) {
                                final startDepth =
                                    depth + 1.0 - _exitFromPromote * 0.65;
                                effectiveDepth = ui.lerpDouble(
                                  startDepth,
                                  depth.toDouble(),
                                  exitT,
                                )!;
                              } else if (depth == 0) {
                                effectiveDepth = 0.0;
                              } else {
                                effectiveDepth = (depth - dragProgress * 0.65)
                                    .clamp(0.0, 2.5);
                              }

                              final dx =
                                  depth == 0 && exiting == null ? _dragX : 0.0;
                              final dy = depth == 0 && exiting == null
                                  ? _dragX.abs() * 0.04
                                  : 0.0;
                              final scale = 1.0 - effectiveDepth * 0.035;
                              final angle = depth == 0 && exiting == null
                                  ? (_dragX / width) * 0.18
                                  : effectiveDepth * 5.8 * math.pi / 180;

                              Widget card;
                              if (depth == 0 && exiting == null) {
                                card = GestureDetector(
                                  onHorizontalDragStart: _loops.length < 2
                                      ? null
                                      : (_) {
                                          if (_snapCtrl.isAnimating) {
                                            _snapCtrl.stop();
                                          }
                                          if (_exitCtrl.isAnimating ||
                                              _exitingLoop != null) {
                                            _exitCtrl.stop();
                                            _exitingLoop = null;
                                          }
                                          setState(() => _dragging = true);
                                        },
                                  onHorizontalDragUpdate: _loops.length < 2
                                      ? null
                                      : (details) => setState(() {
                                          _dragX = (_dragX + details.delta.dx)
                                              .clamp(
                                                -_deckWidth * 1.25,
                                                _deckWidth * 1.25,
                                              );
                                        }),
                                  onHorizontalDragCancel: _loops.length < 2
                                      ? null
                                      : () => _springBack(0),
                                  onHorizontalDragEnd: _loops.length < 2
                                      ? null
                                      : (details) {
                                          final velocity =
                                              details.primaryVelocity ?? 0;
                                          final passed =
                                              _dragX.abs() > width * 0.22 ||
                                              velocity.abs() > 380;
                                          if (!passed) {
                                            _springBack(velocity);
                                            return;
                                          }
                                          final dir = velocity.abs() > 380
                                              ? velocity.sign
                                              : _dragX.sign;
                                          _commitSwipe(
                                            step: dir < 0 ? 1 : -1,
                                            dir: dir,
                                            velocity: velocity,
                                          );
                                        },
                                  child: _FrontLoopCard(
                                    loop: loop,
                                    status: status,
                                    onTap: _showProgress,
                                  ),
                                );
                              } else if (effectiveDepth < 1.0) {
                                final frontOpacity = (1.0 - effectiveDepth)
                                    .clamp(0.0, 1.0);
                                card = Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    _LoopCardBack(
                                      loop: loop,
                                      status: status,
                                      onTap: () => _commitSwipe(
                                        step: depth,
                                        dir: -1.0,
                                      ),
                                    ),
                                    IgnorePointer(
                                      ignoring: depth > 0 || exiting != null,
                                      child: Opacity(
                                        opacity: frontOpacity,
                                        child: _FrontLoopCard(
                                          loop: loop,
                                          status: status,
                                          onTap: _showProgress,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              } else {
                                card = _LoopCardBack(
                                  loop: loop,
                                  status: status,
                                  onTap: () => _commitSwipe(
                                    step: depth,
                                    dir: -1.0,
                                  ),
                                );
                              }

                              return Positioned(
                                left: left + effectiveDepth * spread,
                                top: 18 + effectiveDepth * 2.5,
                                width: width,
                                height: height,
                                child: Transform.translate(
                                  offset: Offset(dx, dy),
                                  child: Transform.rotate(
                                    angle: angle,
                                    child: Transform.scale(
                                      scale: scale,
                                      child: card,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        if (exiting != null)
                          Builder(
                            builder: (_) {
                              final dx = ui.lerpDouble(
                                _exitStartX,
                                _exitTargetX,
                                exitT,
                              )!;
                              final dy = dx.abs() * 0.045;
                              final angle = (dx / width) * 0.19;
                              final opacity =
                                  (1.0 - ((exitT - 0.55) / 0.45).clamp(0.0, 1.0));
                              return Positioned(
                                left: left,
                                top: 18,
                                width: width,
                                height: height,
                                child: IgnorePointer(
                                  child: Transform.translate(
                                    offset: Offset(dx, dy),
                                    child: Transform.rotate(
                                      angle: angle,
                                      child: Opacity(
                                        opacity: opacity,
                                        child: _FrontLoopCard(
                                          loop: exiting,
                                          status: _loopStatus(exiting, today),
                                          onTap: () {},
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          if (_loops.length > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = firstDot; i < firstDot + count; i++)
                  Semantics(
                    button: true,
                    selected: i == _index,
                    label: '第 ${i + 1} 条线索',
                    child: InkWell(
                      onTap: () {
                        final delta = i - _index;
                        if (delta != 0) {
                          _commitSwipe(
                            step: delta,
                            dir: delta > 0 ? -1.0 : 1.0,
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 24,
                        height: 28,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: i == _index ? 15 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: i == _index
                                  ? AppTokens.ink
                                  : const Color(0xffc1cad6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FrontLoopCard extends StatelessWidget {
  const _FrontLoopCard({
    required this.loop,
    required this.status,
    required this.onTap,
  });
  final OpenLoopItem loop;
  final String status;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    elevation: 5,
    shadowColor: Colors.black26,
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.circular(24),
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: AppTokens.ice,
              child: Icon(
                loop.status == 'resolved'
                    ? LucideIcons.check
                    : LucideIcons.clock,
                size: 20,
                color: AppTokens.azure,
              ),
            ),
            Column(
              children: [
                Text(
                  'Day ${loop.createdDay} · $status',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  loop.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  loop.context,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: _muted),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: AppTokens.ink,
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                '查看进展',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LoopCardBack extends StatelessWidget {
  const _LoopCardBack({
    required this.loop,
    required this.status,
    required this.onTap,
  });
  final OpenLoopItem loop;
  final String status;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '切换至${loop.title}',
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.topRight,
        padding: const EdgeInsets.fromLTRB(0, 20, 9, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white70),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xffd7dfe9), Color(0xffeceff5), Color(0xffcfd8e3)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x190f1c2e),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: RotatedBox(
          quarterTurns: 1,
          child: Text(
            'Day ${loop.createdDay} · $status',
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    ),
  );
}

class _LoopHistory extends StatelessWidget {
  const _LoopHistory({
    required this.loop,
    required this.today,
    required this.entries,
  });
  final OpenLoopItem loop;
  final int today;
  final List<DiaryEntry> entries;

  @override
  Widget build(BuildContext context) {
    // The continuity engine appends dated notes to the context on commit.
    final segments = loop.context.split(RegExp(r'\s*->\s*(?=\[Day \d+\])'));
    final records = <String>{
      'Day ${loop.createdDay} · 创建线索',
      if (segments.first.isNotEmpty) segments.first,
      ...segments.skip(1),
    };
    for (final entry in entries.reversed) {
      if (entry.status != 'committed') continue;
      for (final update in _records(entry.proposedDiff['open_loops_updates'])) {
        final note = update['note'];
        if (update['loop_id'] == loop.loopId &&
            note is String &&
            note.isNotEmpty) {
          records.add('[Day ${entry.dayIndex}] $note');
        }
      }
    }
    return Column(
      children: [
        _Badge(_loopStatus(loop, today)),
        const SizedBox(height: 8),
        Text(
          loop.title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xfff4f7fb),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (final s in [
                ...records,
                if (loop.dueDayHint != null) '预计跟进 · Day ${loop.dueDayHint}',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(top: 6),
                        decoration: const BoxDecoration(
                          color: AppTokens.azure,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s,
                          style: const TextStyle(fontSize: 13, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

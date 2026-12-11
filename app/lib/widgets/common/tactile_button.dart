import 'package:flutter/material.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';

class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.label,
    required this.onTap,
    this.dark = false,
    this.icon,
    this.level = HapticLevel.l2,
  });
  final String label;
  final VoidCallback? onTap;
  final bool dark;
  final IconData? icon;
  final HapticLevel level;
  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final fg = widget.dark ? Colors.white : AppTokens.ink;
    return Listener(
      onPointerDown: widget.onTap == null
          ? null
          : (_) => setState(() => pressed = true),
      onPointerUp: (_) => setState(() => pressed = false),
      onPointerCancel: (_) => setState(() => pressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale:
            pressed &&
                widget.onTap != null &&
                !MediaQuery.disableAnimationsOf(context)
            ? 0.97
            : 1,
        curve: Curves.easeOutCubic,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 110),
        child: Opacity(
          opacity: widget.onTap == null ? 0.45 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.dark ? AppTokens.ink : null,
              gradient: widget.dark ? null : AppTokens.hero,
              borderRadius: BorderRadius.circular(99),
              boxShadow: const [AppTokens.shadow],
            ),
            child: TextButton(
              onPressed: widget.onTap == null
                  ? null
                  : () {
                      AppHaptics.pulse(widget.level);
                      widget.onTap!();
                    },
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
                foregroundColor: WidgetStatePropertyAll(fg),
                overlayColor: WidgetStateProperty.resolveWith((s) {
                  return s.contains(WidgetState.pressed)
                      ? Colors.black12
                      : null;
                }),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 17),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// Shared motion tokens and reduced-motion helpers.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 240);
  static const Curve ease = Curves.easeInOutCubic;
  static const Curve settle = Curves.easeOutBack;

  /// Returns true when the OS/accessibility setting requests reduced motion.
  static bool reduceMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  static Duration duration(BuildContext context, [Duration normal = standard]) {
    return reduceMotion(context) ? Duration.zero : normal;
  }
}

/// Tactile press wrapper using slow-in/slow-out easing and follow-through settle.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enforceMinHitTarget;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.enforceMinHitTarget = false,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final content = AnimatedScale(
      scale: (!reduce && _isPressed) ? widget.pressedScale : 1.0,
      duration: reduce ? Duration.zero : AppMotion.fast,
      curve: _isPressed ? Curves.easeOutCubic : AppMotion.settle,
      child: widget.child,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
      onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
      child: widget.enforceMinHitTarget
          ? ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: content,
            )
          : content,
    );
  }
}

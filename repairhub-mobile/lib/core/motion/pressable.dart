import 'package:flutter/material.dart';

import 'app_motion.dart';

/// "Tekan" primitive: scale 0.99 + pressed tint in 80 ms without ripple or MouseRegion.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
    this.backgroundColor,
    this.pressedBackgroundColor,
    this.border,
    this.padding,
    this.minWidth = 48,
    this.minHeight = 48,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? pressedBackgroundColor;
  final BoxBorder? border;
  final EdgeInsetsGeometry? padding;
  final double minWidth;
  final double minHeight;
  final bool enabled;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _isPressed = false;

  void _setPressed(bool next) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_isPressed != next) {
      setState(() => _isPressed = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final bool interactive = widget.enabled && widget.onTap != null;
    final Color? effectiveColor = _isPressed
        ? (widget.pressedBackgroundColor ?? widget.backgroundColor)
        : widget.backgroundColor;

    Widget content = widget.child;
    if (effectiveColor != null ||
        widget.border != null ||
        widget.padding != null) {
      content = AnimatedContainer(
        duration: motion.press,
        curve: motion.pressCurve,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: effectiveColor,
          borderRadius: widget.borderRadius,
          border: widget.border,
        ),
        child: content,
      );
    }

    content = AnimatedScale(
      scale: (_isPressed && !motion.reducedMotion) ? AppMotion.pressScale : 1.0,
      duration: motion.press,
      curve: motion.pressCurve,
      child: content,
    );

    if (widget.minWidth > 0 || widget.minHeight > 0) {
      content = ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.minWidth,
          minHeight: widget.minHeight,
        ),
        child: content,
      );
    }

    if (!interactive) {
      return content;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: content,
    );
  }
}

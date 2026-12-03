import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_typography.dart';
import 'app_motion.dart';

/// Formats Indonesian Rupiah (`Rp 450.000`) with tabular numerals and "Tukar"
/// directional vertical shift (6 px) when [amount] changes.
class RupiahText extends StatefulWidget {
  const RupiahText({
    super.key,
    required this.amount,
    this.prefix = '',
    this.style,
    this.emphasized = false,
    this.maxLines = 1,
    this.textAlign,
  });

  final num amount;
  final String prefix;
  final TextStyle? style;

  /// Uses `expand` (160 ms) for prominent totals such as "Perkiraan total",
  /// otherwise `stateChange` (120 ms).
  final bool emphasized;
  final int maxLines;
  final TextAlign? textAlign;

  static String format(num value, {String prefix = ''}) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return '$prefix${formatter.format(value.round())}';
  }

  @override
  State<RupiahText> createState() => _RupiahTextState();
}

class _RupiahTextState extends State<RupiahText> {
  int _direction = 1;

  @override
  void didUpdateWidget(covariant RupiahText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amount != widget.amount) {
      _direction = widget.amount >= oldWidget.amount ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final duration = widget.emphasized ? motion.expand : motion.stateChange;
    final curve = widget.emphasized ? motion.expandCurve : motion.stateChangeCurve;
    final formatted = RupiahText.format(widget.amount, prefix: widget.prefix);
    final TextStyle effectiveStyle =
        (widget.style ?? AppTypography.mono()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: curve,
      switchOutCurve: curve,
      transitionBuilder: (Widget child, Animation<double> animation) {
        if (motion.reducedMotion) return child;
        final bool isIncoming = child.key == ValueKey<String>(formatted);
        final double shift = isIncoming
            ? (1.0 - animation.value) * AppMotion.rupiahShiftPx * _direction
            : -(1.0 - animation.value) * AppMotion.rupiahShiftPx * _direction;
        return FadeTransition(
          opacity: animation,
          child: Transform.translate(
            offset: Offset(0, shift),
            child: child,
          ),
        );
      },
      child: Text(
        formatted,
        key: ValueKey<String>(formatted),
        style: effectiveStyle,
        maxLines: widget.maxLines,
        overflow: TextOverflow.ellipsis,
        textAlign: widget.textAlign,
      ),
    );
  }
}

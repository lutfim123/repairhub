import 'package:flutter/material.dart';

import '../motion/pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Signature ticket-stub card: 20px radius, 1px hairline border, notched
/// left/right edges aligned with an internal dashed hairline divider, zero shadow.
class TicketStubCard extends StatelessWidget {
  const TicketStubCard({
    super.key,
    required this.header,
    required this.body,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.base),
  });

  final Widget header;
  final Widget body;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final Widget stub = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: padding,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.card),
            ),
            border: Border(
              top: BorderSide(color: AppColors.hairline, width: 1),
              left: BorderSide(color: AppColors.hairline, width: 1),
              right: BorderSide(color: AppColors.hairline, width: 1),
            ),
          ),
          child: header,
        ),
        const SizedBox(
          height: 20,
          width: double.infinity,
          child: CustomPaint(
            painter: _TicketNotchDividerPainter(),
          ),
        ),
        Container(
          padding: padding,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(AppRadius.card),
            ),
            border: Border(
              bottom: BorderSide(color: AppColors.hairline, width: 1),
              left: BorderSide(color: AppColors.hairline, width: 1),
              right: BorderSide(color: AppColors.hairline, width: 1),
            ),
          ),
          child: body,
        ),
      ],
    );

    if (onTap == null) return stub;
    return AppPressable(
      onTap: onTap,
      borderRadius: AppRadius.cardAll,
      minHeight: 48,
      minWidth: 0,
      child: stub,
    );
  }
}

class _TicketNotchDividerPainter extends CustomPainter {
  const _TicketNotchDividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double midY = h / 2;
    const double r = 9.5;

    final Path fillPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, midY - r)
      ..arcToPoint(
        Offset(w, midY + r),
        radius: const Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..lineTo(0, midY + r)
      ..arcToPoint(
        Offset(0, midY - r),
        radius: const Radius.circular(r),
        clockwise: false,
      )
      ..close();

    final Paint fillPaint = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    final Paint borderPaint = Paint()
      ..color = AppColors.hairline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final Path leftBorder = Path()
      ..moveTo(0.5, 0)
      ..lineTo(0.5, midY - r)
      ..arcToPoint(
        Offset(0.5, midY + r),
        radius: const Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(0.5, h);
    canvas.drawPath(leftBorder, borderPaint);

    final Path rightBorder = Path()
      ..moveTo(w - 0.5, 0)
      ..lineTo(w - 0.5, midY - r)
      ..arcToPoint(
        Offset(w - 0.5, midY + r),
        radius: const Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(w - 0.5, h);
    canvas.drawPath(rightBorder, borderPaint);

    const double dashWidth = 5;
    const double dashGap = 4;
    double x = r + 5;
    final double endX = w - r - 5;
    while (x < endX) {
      final double nextX = (x + dashWidth).clamp(0, endX);
      canvas.drawLine(
        Offset(x, midY),
        Offset(nextX, midY),
        borderPaint,
      );
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Simple hairline-bordered surface card (radius 20, 1px hairline, zero shadow).
class RepairHubCard extends StatelessWidget {
  const RepairHubCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.base),
    this.backgroundColor = AppColors.surface,
    this.borderColor = AppColors.hairline,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: child,
    );
  }
}

/// Dashed horizontal hairline divider used inside cards.
class DashedHairlineDivider extends StatelessWidget {
  const DashedHairlineDivider({super.key, this.horizontalMargin = 0});

  final double horizontalMargin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
      child: const SizedBox(
        height: 1,
        width: double.infinity,
        child: CustomPaint(painter: _DashedLinePainter()),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.hairline
      ..strokeWidth = 1;
    double x = 0;
    const dash = 5.0;
    const gap = 4.0;
    while (x < size.width) {
      final end = (x + dash).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, 0.5), Offset(end, 0.5), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

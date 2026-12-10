import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/money.dart';

/// Компактный график кривой спроса от цены «Спрос от цены» (макет N15).
class DemandCurveMiniChart extends StatelessWidget {
  final Money basePrice;
  final int baseDemand;
  final Money newPrice;
  final int newDemand;
  final double elasticity;

  const DemandCurveMiniChart({
    super.key,
    required this.basePrice,
    required this.baseDemand,
    required this.newPrice,
    required this.newDemand,
    required this.elasticity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Спрос от цены',
                      style: AppTextStyles.titleMedium,
                    ),
                    Text(
                      'шт./день',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Эластичность ${elasticity.toStringAsFixed(2).replaceAll('.', ',')}',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 114,
            width: double.infinity,
            child: CustomPaint(
              painter: _DemandCurvePainter(
                basePrice: basePrice,
                baseDemand: baseDemand,
                newPrice: newPrice,
                newDemand: newDemand,
                elasticity: elasticity,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: Text(
              'Цена с НДС',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemandCurvePainter extends CustomPainter {
  final Money basePrice;
  final int baseDemand;
  final Money newPrice;
  final int newDemand;
  final double elasticity;

  _DemandCurvePainter({
    required this.basePrice,
    required this.baseDemand,
    required this.newPrice,
    required this.newDemand,
    required this.elasticity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p0 = basePrice.kopecks / 100.0;
    final q0 = baseDemand.toDouble();
    if (p0 <= 0 || q0 <= 0) return;

    final isPriceSame = basePrice == newPrice;

    // Диапазон цен [0.7 * P0 .. 1.3 * P0]
    final pMin = 0.7 * p0;
    final pMax = 1.3 * p0;
    final pRange = pMax - pMin;

    // Спрос на краях диапазона
    final qAtMin = math.pow(pMin / p0, elasticity) * q0;
    final qAtMax = math.pow(pMax / p0, elasticity) * q0;
    final qMax = math.max(qAtMin, qAtMax);
    final qMin = math.max(1.0, math.min(qAtMin, qAtMax));
    final qSpan = (qMax - qMin) > 0 ? (qMax - qMin) : 1.0;

    const paddingLeft = 36.0;
    const paddingRight = 36.0;
    final graphWidth = size.width - paddingLeft - paddingRight;

    const topY = 26.0;
    final bottomY = size.height - 24.0;
    final graphHeight = bottomY - topY;

    // 1. Горизонтальная сетка
    final gridPaint = Paint()
      ..color = AppColors.cardBorder
      ..strokeWidth = 1.0;
    for (var i = 0; i <= 2; i++) {
      final y = topY + i * (graphHeight / 2);
      canvas.drawLine(
        Offset(paddingLeft, y),
        Offset(size.width - paddingRight, y),
        gridPaint,
      );
    }

    // 2. Гладкая нисходящая кривая спроса
    final linePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final path = Path();
    const steps = 30;
    for (var i = 0; i <= steps; i++) {
      final p = pMin + pRange * (i / steps);
      final q = math.pow(p / p0, elasticity) * q0;
      final px = paddingLeft + ((p - pMin) / pRange) * graphWidth;
      final py = bottomY - ((q - qMin) / qSpan) * graphHeight;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    canvas.drawPath(path, linePaint);

    final dashPaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.4)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // 3. Базовая точка (P0, Q0)
    final x0 = paddingLeft + ((p0 - pMin) / pRange) * graphWidth;
    final y0 = bottomY - ((q0 - qMin) / qSpan) * graphHeight;

    _drawDashedLine(canvas, Offset(x0, y0), Offset(x0, bottomY), dashPaint);

    final circlePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final circleBorder = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(Offset(x0, y0), 4.5, circlePaint);
    canvas.drawCircle(Offset(x0, y0), 4.5, circleBorder);

    // 4. Новая точка (P1, Q1), если отличается
    double? x1;
    double? y1;
    if (!isPriceSame) {
      final p1 = newPrice.kopecks / 100.0;
      final q1 = newDemand.toDouble();
      x1 = (paddingLeft + ((p1 - pMin) / pRange) * graphWidth).clamp(
        paddingLeft,
        size.width - paddingRight,
      );
      y1 = bottomY - ((q1 - qMin) / qSpan) * graphHeight;

      _drawDashedLine(canvas, Offset(x1, y1), Offset(x1, bottomY), dashPaint);

      final dotPaint = Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x1, y1), 4.5, dotPaint);

      // Подпись нового спроса (приподнята над кривой с фоновой подложкой)
      _drawText(
        canvas,
        '$newDemand шт.',
        Offset(x1, math.max(2.0, y1 - 21)),
        AppColors.primaryDark,
        FontWeight.bold,
        withBackdrop: true,
      );

      // Подпись новой цены
      _drawText(
        canvas,
        formatMoney(newPrice),
        Offset(x1, size.height - 10),
        AppColors.primaryDark,
        FontWeight.w700,
      );
    }

    // Подпись базового спроса (приподнята над кривой с фоновой подложкой)
    _drawText(
      canvas,
      '$baseDemand шт.',
      Offset(x0, math.max(2.0, y0 - 21)),
      AppColors.primary,
      FontWeight.bold,
      withBackdrop: true,
    );

    // Подпись базовой цены
    _drawText(
      canvas,
      formatMoney(basePrice),
      Offset(x0, size.height - 10),
      isPriceSame ? AppColors.primaryDark : AppColors.textSecondary,
      FontWeight.w600,
    );

    // Подписи min и max цен по оси X
    _drawText(
      canvas,
      formatMoney(Money.fromByn(pMin)),
      Offset(paddingLeft, size.height - 10),
      AppColors.textMuted,
      FontWeight.normal,
    );
    _drawText(
      canvas,
      formatMoney(Money.fromByn(pMax)),
      Offset(size.width - paddingRight, size.height - 10),
      AppColors.textMuted,
      FontWeight.normal,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dashHeight = 3.0;
    const dashSpace = 3.0;
    var startY = p1.dy;
    while (startY < p2.dy) {
      canvas.drawLine(
        Offset(p1.dx, startY),
        Offset(p1.dx, startY + dashHeight),
        paint,
      );
      startY += dashHeight + dashSpace;
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color,
    FontWeight weight, {
    bool withBackdrop = false,
  }) {
    final textSpan = TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: 10, fontWeight: weight),
    );
    final tp = TextPainter(
      text: textSpan,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    final topLeft = Offset(offset.dx - tp.width / 2, offset.dy);
    if (withBackdrop) {
      final bgRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          topLeft.dx - 4,
          topLeft.dy - 1,
          tp.width + 8,
          tp.height + 2,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        bgRect,
        Paint()..color = AppColors.surfaceSubtle.withValues(alpha: 0.92),
      );
    }
    tp.paint(canvas, topLeft);
  }

  @override
  bool shouldRepaint(covariant _DemandCurvePainter oldDelegate) {
    return oldDelegate.basePrice != basePrice ||
        oldDelegate.baseDemand != baseDemand ||
        oldDelegate.newPrice != newPrice ||
        oldDelegate.newDemand != newDemand ||
        oldDelegate.elasticity != elasticity;
  }
}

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Спрос от цены', style: AppTextStyles.titleMedium),
                  Text(
                    'шт./день',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Эластичность ${elasticity.toStringAsFixed(2)}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 90,
            width: double.infinity,
            child: CustomPaint(
              painter: _DemandCurvePainter(
                basePrice: basePrice,
                baseDemand: baseDemand,
                newPrice: newPrice,
                newDemand: newDemand,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: Text(
              'Цена с НДС, Br',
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

  _DemandCurvePainter({
    required this.basePrice,
    required this.baseDemand,
    required this.newPrice,
    required this.newDemand,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final gridPaint = Paint()
      ..color = AppColors.cardBorder
      ..strokeWidth = 1.0;

    final dashPaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.4)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Сетка
    for (var i = 0; i <= 2; i++) {
      final y = size.height * 0.15 + i * (size.height * 0.6 / 2);
      canvas.drawLine(Offset(20, y), Offset(size.width - 20, y), gridPaint);
    }

    final p0 = basePrice.kopecks.toDouble();
    final p1 = newPrice.kopecks.toDouble();
    final isPriceSame = p0 == p1;

    final x0 = p0 <= p1 ? size.width * 0.25 : size.width * 0.75;
    final x1 = isPriceSame
        ? x0
        : (p0 <= p1 ? size.width * 0.75 : size.width * 0.25);

    final maxQ = (baseDemand > newDemand ? baseDemand : newDemand).toDouble();
    final minQ = (baseDemand < newDemand ? baseDemand : newDemand).toDouble();
    final qSpan = (maxQ - minQ) > 0 ? (maxQ - minQ) : 50.0;

    final y0 =
        size.height * 0.75 -
        ((baseDemand - minQ) / qSpan) * (size.height * 0.5);
    final y1 =
        size.height * 0.75 - ((newDemand - minQ) / qSpan) * (size.height * 0.5);

    // Вертикальные пунктиры
    _drawDashedLine(
      canvas,
      Offset(x0, y0),
      Offset(x0, size.height * 0.85),
      dashPaint,
    );
    if (!isPriceSame) {
      _drawDashedLine(
        canvas,
        Offset(x1, y1),
        Offset(x1, size.height * 0.85),
        dashPaint,
      );
    }

    // Соединительная линия
    if (!isPriceSame) {
      canvas.drawLine(Offset(x0, y0), Offset(x1, y1), linePaint);
    }

    // Точка 0 (базовая)
    final circlePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final circleBorder = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(Offset(x0, y0), 4.5, circlePaint);
    canvas.drawCircle(Offset(x0, y0), 4.5, circleBorder);

    // Точка 1 (новая)
    final dotPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(x1, y1), 4.5, dotPaint);

    // Подписи спроса
    _drawText(
      canvas,
      '$baseDemand шт./день',
      Offset(x0, y0 - 16),
      AppColors.primary,
      FontWeight.bold,
    );

    if (!isPriceSame) {
      _drawText(
        canvas,
        '$newDemand шт./день',
        Offset(x1, y1 - 16),
        AppColors.textPrimary,
        FontWeight.w600,
      );
    }

    // Подписи цен
    _drawText(
      canvas,
      '${formatMoney(basePrice)} Br',
      Offset(x0, size.height * 0.90),
      AppColors.textSecondary,
      FontWeight.normal,
    );

    if (!isPriceSame) {
      _drawText(
        canvas,
        '${formatMoney(newPrice)} Br',
        Offset(x1, size.height * 0.90),
        AppColors.textSecondary,
        FontWeight.normal,
      );
    }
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
    FontWeight weight,
  ) {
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
    tp.paint(canvas, Offset(offset.dx - tp.width / 2, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _DemandCurvePainter oldDelegate) {
    return oldDelegate.basePrice != basePrice ||
        oldDelegate.baseDemand != baseDemand ||
        oldDelegate.newPrice != newPrice ||
        oldDelegate.newDemand != newDemand;
  }
}

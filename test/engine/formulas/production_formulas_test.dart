import 'package:economic_lab/engine/formulas/production.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Production Formulas (B01: Bottlenecks, Materials & Efficiency)', () {
    test(
      'marginPerBottleneckUnit calculates margin per bottleneck resource unit',
      () {
        // Батон: цена без НДС 1.91 Br, переменные 0.59 Br, загрузка печи 1.0 ед/шт
        // Маржа на ед. печи = (1.91 - 0.59) / 1.0 = 1.32 Br
        final batonMargin = marginPerBottleneckUnit(
          unitPriceNet: Money.parse('1.91'),
          unitVariableCost: Money.parse('0.59'),
          resourcePerUnit: 1.0,
        );
        expect(batonMargin.isDefined, isTrue);
        expect(batonMargin.valueOrThrow, equals(Money.parse('1.32')));

        // Булочка с маком: цена без НДС 1.45 Br, переменные 0.41 Br, загрузка печи 0.4 ед/шт
        // Маржа на ед. печи = (1.45 - 0.41) / 0.4 = 1.04 / 0.4 = 2.60 Br/ед.
        final bunMargin = marginPerBottleneckUnit(
          unitPriceNet: Money.parse('1.45'),
          unitVariableCost: Money.parse('0.41'),
          resourcePerUnit: 0.4,
        );
        expect(bunMargin.isDefined, isTrue);
        expect(bunMargin.valueOrThrow, equals(Money.parse('2.60')));

        // Круассан: лимит труда пекаря: время 3.0 мин/шт, маржа 2.52 Br -> 0.84 Br/мин
        final croissantLaborMargin = marginPerBottleneckUnit(
          unitPriceNet: Money.parse('3.18'),
          unitVariableCost: Money.parse('0.66'),
          resourcePerUnit: 3.0,
        );
        expect(croissantLaborMargin.isDefined, isTrue);
        expect(croissantLaborMargin.valueOrThrow, equals(Money.parse('0.84')));

        // Граничные и недопустимые условия
        expect(
          marginPerBottleneckUnit(
            unitPriceNet: Money.parse('1.91'),
            unitVariableCost: Money.parse('0.59'),
            resourcePerUnit: 0.0,
          ).isDefined,
          isFalse,
        );
        expect(
          marginPerBottleneckUnit(
            unitPriceNet: Money.parse('1.91'),
            unitVariableCost: Money.parse('0.59'),
            resourcePerUnit: -1.5,
          ).isDefined,
          isFalse,
        );
      },
    );

    test('materialUtilizationRatio & wasteShare calculate correctly', () {
      // Готовое изделие 400 г при норме расхода сырья 440 г:
      // K_им = 400 / 440 ≈ 0.909091
      // Доля отходов = 1 - K_им ≈ 0.090909
      final kim = materialUtilizationRatio(netWeight: 400.0, normWeight: 440.0);
      expect(kim.isDefined, isTrue);
      expect(kim.valueOrThrow, closeTo(400.0 / 440.0, 0.0001));

      final waste = wasteShare(netWeight: 400.0, normWeight: 440.0);
      expect(waste.isDefined, isTrue);
      expect(waste.valueOrThrow, closeTo(1.0 - (400.0 / 440.0), 0.0001));

      // Граничные и недопустимые условия
      expect(
        materialUtilizationRatio(netWeight: 400.0, normWeight: 0.0).isDefined,
        isFalse,
      );
      expect(
        materialUtilizationRatio(netWeight: 400.0, normWeight: -10.0).isDefined,
        isFalse,
      );
      expect(
        materialUtilizationRatio(netWeight: -5.0, normWeight: 440.0).isDefined,
        isFalse,
      );

      expect(wasteShare(netWeight: 400.0, normWeight: 0.0).isDefined, isFalse);
      expect(
        wasteShare(netWeight: -10.0, normWeight: 440.0).isDefined,
        isFalse,
      );
    });

    test(
      'materialProductivity, materialIntensity & returnOnMaterialCosts calculate correctly',
      () {
        // Данные ориентировочного месяца «Пекарни „Успех“» (ECONOMIC_MODEL §11.8):
        // Выручка без НДС = 36 535 Br, Материальные затраты = 10 455 Br, Прибыль = 3 687 Br
        final revenue = Money.parse('36535.00');
        final matCosts = Money.parse('10455.00');
        final profit = Money.parse('3687.00');

        // Материалоотдача = Выручка / МЗ
        final prod = materialProductivity(
          revenue: revenue,
          materialCosts: matCosts,
        );
        expect(prod.isDefined, isTrue);
        expect(prod.valueOrThrow, closeTo(36535.0 / 10455.0, 0.0001));

        // Материалоёмкость = МЗ / Выручка = 1 / Материалоотдача
        final intensity = materialIntensity(
          materialCosts: matCosts,
          revenue: revenue,
        );
        expect(intensity.isDefined, isTrue);
        expect(intensity.valueOrThrow, closeTo(10455.0 / 36535.0, 0.0001));
        expect(
          prod.valueOrThrow * intensity.valueOrThrow,
          closeTo(1.0, 0.000001),
        );

        // Рентабельность материальных затрат = Прибыль / МЗ * 100%
        final romc = returnOnMaterialCosts(
          profit: profit,
          materialCosts: matCosts,
        );
        expect(romc.isDefined, isTrue);
        expect(romc.valueOrThrow, closeTo((3687.0 / 10455.0) * 100.0, 0.0001));

        // Граничные и недопустимые условия
        expect(
          materialProductivity(
            revenue: revenue,
            materialCosts: Money.zero,
          ).isDefined,
          isFalse,
        );
        expect(
          materialIntensity(
            materialCosts: matCosts,
            revenue: Money.zero,
          ).isDefined,
          isFalse,
        );
        expect(
          returnOnMaterialCosts(
            profit: profit,
            materialCosts: Money.zero,
          ).isDefined,
          isFalse,
        );
      },
    );
  });
}

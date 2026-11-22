import 'dart:math';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/money.dart';

/// Описание одной доступной антикризисной меры (макет N16_anticrisis_measures).
class AnticrisisMeasure {
  final String id;
  final String title;
  final String description;
  final Money cashImpact30Days;
  final String riskLabel;
  final Color riskColor;
  final Money profitImpactPerMonth;

  const AnticrisisMeasure({
    required this.id,
    required this.title,
    required this.description,
    required this.cashImpact30Days,
    required this.riskLabel,
    this.riskColor = AppColors.warning,
    required this.profitImpactPerMonth,
  });

  /// Все 6 стандартных мер из макета N16_anticrisis_measures.
  static const List<AnticrisisMeasure> all = [
    AnticrisisMeasure(
      id: 'overdraft',
      title: 'Овердрафт 10 000 Br',
      description: '16% годовых · проценты ≈ 133 Br/мес.',
      cashImpact30Days: Money(1000000),
      riskLabel: 'Средний риск',
      riskColor: AppColors.warning,
      profitImpactPerMonth: Money(-13300),
    ),
    AnticrisisMeasure(
      id: 'supplier_deferral',
      title: 'Отсрочка оплаты муки',
      description: 'На 14 дней · доплата не задана',
      cashImpact30Days: Money(140000),
      riskLabel: 'Средний риск',
      riskColor: AppColors.warning,
      profitImpactPerMonth: Money.zero,
    ),
    AnticrisisMeasure(
      id: 'reduce_plan',
      title: 'Сократить план на 10%',
      description: 'Ниже выпуск · прямой платёж 0 Br',
      cashImpact30Days: Money(42000),
      riskLabel: 'Средний риск',
      riskColor: AppColors.warning,
      profitImpactPerMonth: Money(-15000),
    ),
    AnticrisisMeasure(
      id: 'clearance_sale',
      title: 'Распродажа остатков',
      description: 'Скидка 30% на остатки',
      cashImpact30Days: Money(18000),
      riskLabel: 'Низкий риск',
      riskColor: AppColors.primary,
      profitImpactPerMonth: Money(18000),
    ),
    AnticrisisMeasure(
      id: 'sell_equipment',
      title: 'Продать расстоечный шкаф',
      description: 'Остаточная стоимость 5 717 Br',
      cashImpact30Days: Money(500000),
      riskLabel: 'Мощность −50%',
      riskColor: AppColors.danger,
      profitImpactPerMonth: Money.zero,
    ),
    AnticrisisMeasure(
      id: 'cut_cleaner',
      title: 'Сократить уборщика',
      description: 'Пособие 600 Br · экономия 808 Br/мес.',
      cashImpact30Days: Money(20800),
      riskLabel: 'Низкий риск',
      riskColor: AppColors.primary,
      profitImpactPerMonth: Money(20800),
    ),
  ];

  /// Применяет выбранные антикризисные меры к состоянию предприятия.
  static void applyMeasures(
    Enterprise enterprise,
    List<String> measureIds,
    DateTime? _,
  ) {
    final curDate = enterprise.currentDate;

    for (final id in measureIds) {
      switch (id) {
        case 'overdraft':
          enterprise.isOverdraftEnabled = true;

        case 'supplier_deferral':
          enterprise.extraSupplierDeferralDays['flour'] = 14;

        case 'reduce_plan':
          for (final p in enterprise.preset.products) {
            final cur =
                enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
            enterprise.productionPlan[p.id] = max(0, (cur * 0.90).round());
          }

        case 'clearance_sale':
          // Распродажа остатков со скидкой 30%
          for (final p in enterprise.preset.products) {
            final stock = enterprise.finishedGoodsStock[p.id] ?? 0;
            if (stock > 0) {
              final regularPrice =
                  enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
              final discountedPrice = regularPrice.multiplyRate(0.70);
              final revenueGross = discountedPrice * stock;
              const vatRateBp = 1000;
              final vat = revenueGross.vatFromGross(vatRateBp);

              enterprise.ledger.post(
                date: curDate,
                debit: Account.a51,
                credit: Account.a90Revenue,
                amount: revenueGross,
                description: 'Антикризисная распродажа остатков (${p.name})',
                tags: ['crisis', 'clearance', p.id],
              );

              if (vat > Money.zero) {
                enterprise.ledger.post(
                  date: curDate,
                  debit: Account.a90Vat,
                  credit: Account.a68Vat,
                  amount: vat,
                  description: 'НДС с антикризисной распродажи',
                  tags: ['crisis', 'vat'],
                );
              }

              final bookVal =
                  enterprise.finishedGoodsBookValue[p.id] ?? Money.zero;
              enterprise.finishedGoodsStock[p.id] = 0;
              enterprise.finishedGoodsBookValue[p.id] = Money.zero;

              if (bookVal > Money.zero) {
                enterprise.ledger.post(
                  date: curDate,
                  debit: Account.a90Cost,
                  credit: Account.a43,
                  amount: bookVal,
                  description:
                      'Себестоимость распроданных остатков (${p.name})',
                  tags: ['crisis', 'cogs', p.id],
                );
              }
            }
          }

        case 'sell_equipment':
          // Продажа расстоечного шкафа за 5 000 Br
          const saleGross = Money(500000);
          final vat = saleGross.vatFromGross(2000);

          enterprise.ledger.post(
            date: curDate,
            debit: Account.a62,
            credit: Account.a91,
            amount: saleGross,
            description: 'Продажа расстоечного шкафа (антикризисная мера)',
            tags: ['crisis', 'disposal'],
          );

          if (vat > Money.zero) {
            enterprise.ledger.post(
              date: curDate,
              debit: Account.a91,
              credit: Account.a68Vat,
              amount: vat,
              description: 'НДС от продажи оборудования',
              tags: ['crisis', 'vat_out'],
            );
          }

          enterprise.ledger.post(
            date: curDate,
            debit: Account.a51,
            credit: Account.a62,
            amount: saleGross,
            description: 'Поступление средств от продажи расстоечного шкафа',
            tags: ['crisis', 'cash'],
          );

          enterprise.equipmentCapacityMultipliers['proofer'] = 0.50;

        case 'cut_cleaner':
          // Сокращение уборщика с выплатой выходного пособия 600 Br
          const severance = Money(60000);
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a26,
            credit: Account.a70,
            amount: severance,
            description: 'Выходное пособие сокращаемому сотруднику',
            tags: ['crisis', 'severance'],
          );

          enterprise.ledger.post(
            date: curDate,
            debit: Account.a70,
            credit: Account.a51,
            amount: severance,
            description: 'Выплата выходного пособия',
            tags: ['crisis', 'payroll'],
          );

          enterprise.employees.removeWhere(
            (emp) => emp.position.toLowerCase().contains('убор'),
          );
      }
    }
  }
}

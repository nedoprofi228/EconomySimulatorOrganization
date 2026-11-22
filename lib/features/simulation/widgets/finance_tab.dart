import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/money.dart';
import '../bloc/simulation_bloc.dart';

/// Вкладка «Финансы» панели предприятия (SCREENS.md §72).
class FinanceTab extends StatelessWidget {
  final SimView view;

  const FinanceTab({super.key, required this.view});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Денежные счета предприятия
          SectionCard(
            title: 'Денежные средства',
            subtitle: 'Остатки в кассе и на банковских счетах',
            child: Column(
              children: [
                ValueRow(
                  label: 'Расчётный счёт в банке (сч. 51)',
                  value: formatMoney(view.cash),
                ),
                ValueRow(
                  label: 'Касса предприятия (сч. 50)',
                  value: formatMoney(Money.zero),
                ),
                ValueRow(
                  label: 'Денежные средства в пути (сч. 57, эквайринг)',
                  value: formatMoney(Money.zero),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 2. Банковский кредит
          const SectionCard(
            title: 'Кредит на открытие бизнеса (сч. 67)',
            subtitle: '30 000 Br · 14% годовых · 36 месяцев',
            child: Column(
              children: [
                ValueRow(
                  label: 'Остаток основного долга',
                  value: '27 251,04 Br',
                ),
                ValueRow(label: 'Ежемесячный аннуитет', value: '1 025,33 Br'),
                ValueRow(
                  label: 'Дата следующего платежа',
                  value: '5-е число месяца',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 3. Налоги и сборы к уплате
          const SectionCard(
            title: 'Расчёты по налогам и сборам (сч. 68, 69)',
            subtitle: 'Обязательства перед бюджетом РБ',
            child: Column(
              children: [
                ValueRow(
                  label: 'НДС к уплате (сч. 68.НДС)',
                  value: 'Срок: 22-е число квартала',
                ),
                ValueRow(
                  label: 'Налог на прибыль (сч. 68.Прибыль)',
                  value: 'Срок: 22-е число квартала',
                ),
                ValueRow(
                  label: 'ФСЗН (сч. 69, 34% + 1%)',
                  value: 'Срок: 5-е число месяца',
                ),
                ValueRow(
                  label: 'Подоходный налог (сч. 68.Подоходный, 13%)',
                  value: 'Срок: 5-е число месяца',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Календарь платежей (N04)'),
              onPressed: () => context.push(AppRoutePaths.paymentCalendar),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

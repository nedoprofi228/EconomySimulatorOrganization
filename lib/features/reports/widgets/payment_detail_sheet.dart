import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/model/obligation.dart';
import '../../../engine/money.dart';

/// Статус платежа для календаря.
enum PaymentCalendarStatus { paid, today, scheduled, overdue }

/// Метаданные платежа для календаря и карточек.
class CalendarPaymentMeta {
  final Obligation obligation;
  final PaymentCalendarStatus status;
  final String accountInfo;
  final String legalBasis;
  final String details;
  final String categoryName;
  final String
  categoryGroup; // 'staff_tax', 'rent_services', 'loan', 'suppliers', 'other'

  const CalendarPaymentMeta({
    required this.obligation,
    required this.status,
    required this.accountInfo,
    required this.legalBasis,
    required this.details,
    required this.categoryName,
    required this.categoryGroup,
  });

  static CalendarPaymentMeta fromObligation(
    Obligation ob, {
    required PaymentCalendarStatus status,
  }) {
    switch (ob.type) {
      case ObligationType.payrollSalary:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 70  Кт 51',
          legalBasis: 'ст. 73 Трудового кодекса РБ',
          details:
              'Окончательный расчёт с работниками за отработанный месяц (60% оклада). '
              'Выплачивается 5-го числа одновременно с уплатой налогов и взносов.',
          categoryName: 'Зарплата и налоги',
          categoryGroup: 'staff_tax',
        );

      case ObligationType.payrollAdvance:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 70  Кт 51',
          legalBasis: 'ст. 73 Трудового кодекса РБ',
          details:
              'Плановый аванс по заработной плате за первую половину месяца (40% оклада). '
              'Выплачивается 20-го числа.',
          categoryName: 'Зарплата и налоги',
          categoryGroup: 'staff_tax',
        );

      case ObligationType.payrollIncomeTax:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 68.Подоходный  Кт 51',
          legalBasis: 'ст. 214 Налогового кодекса РБ (ставка 13%)',
          details:
              'Подоходный налог с физических лиц. Удерживается налоговым агентом '
              'из заработной платы и перечисляется в бюджет одновременно с выплатой.',
          categoryName: 'Зарплата и налоги',
          categoryGroup: 'staff_tax',
        );

      case ObligationType.payrollFszn:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 69  Кт 51',
          legalBasis: 'Закон РБ № 118-З (общая ставка 35%: 34% + 1%)',
          details:
              'Обязательные страховые взносы в ФСЗН: 34% за счёт нанимателя '
              '+ 1% пенсионный взнос, удержанный из заработной платы работника.',
          categoryName: 'Зарплата и налоги',
          categoryGroup: 'staff_tax',
        );

      case ObligationType.payrollInsurance:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 76.Белгосстрах  Кт 51',
          legalBasis: 'Указ Президента РБ № 530 (ставка 0,6%)',
          details:
              'Обязательное страхование от несчастных случаев на производстве '
              'и профессиональных заболеваний.',
          categoryName: 'Зарплата и налоги',
          categoryGroup: 'staff_tax',
        );

      case ObligationType.vatTax:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 68.НДС  Кт 51',
          legalBasis: 'гл. 14 Налогового кодекса РБ (ставка 20%)',
          details:
              'НДС к уплате в бюджет. Рассчитывается как исходящий НДС минус '
              'принятый к зачёту входной НДС за налоговый период (срок: 22-е число).',
          categoryName: 'Зарплата и налоги',
          categoryGroup: 'staff_tax',
        );

      case ObligationType.profitTax:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 68.Прибыль  Кт 51',
          legalBasis: 'гл. 16 Налогового кодекса РБ (ставка 20%)',
          details:
              'Налог на прибыль за отчётный квартал нарастающим итогом с начала года '
              'с учётом переноса убытков предыдущих лет (срок: 22-е число).',
          categoryName: 'Зарплата и налоги',
          categoryGroup: 'staff_tax',
        );

      case ObligationType.rent:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 26, 18  Кт 51 (через сч. 60/76)',
          legalBasis: 'Договор аренды помещения (35 Br/м²)',
          details:
              'Аренда 100 м² производственного помещения пекарни. '
              'Предоплата до 5-го числа месяца. Включает НДС 20% (583,33 Br).',
          categoryName: 'Аренда и услуги',
          categoryGroup: 'rent_services',
        );

      case ObligationType.utilities:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 26, 18  Кт 51 (через сч. 76)',
          legalBasis: 'Договор на энергоснабжение и коммунальные услуги',
          details:
              'Коммунальные платежи и базовая электроэнергия за предыдущий месяц. '
              'Срок оплаты: до 15-го числа. Включает НДС 20% (220,00 Br).',
          categoryName: 'Аренда и услуги',
          categoryGroup: 'rent_services',
        );

      case ObligationType.accountingService:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 26  Кт 51 (через сч. 76)',
          legalBasis: 'Договор возмездного оказания услуг',
          details:
              'Бухгалтерский и налоговый учёт на аутсорсинге. '
              'Срок оплаты: до 10-го числа. Без НДС (исполнитель на УСН).',
          categoryName: 'Аренда и услуги',
          categoryGroup: 'rent_services',
        );

      case ObligationType.telecomAndSoftware:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 26, 18  Кт 51 (через сч. 76)',
          legalBasis: 'Договоры на услуги связи и сервис ПО',
          details:
              'Связь, кассовое обслуживание, лицензия учётного ПО и санобработка. '
              'Срок: до 10-го числа. Включает НДС 20% (80,00 Br).',
          categoryName: 'Аренда и услуги',
          categoryGroup: 'rent_services',
        );

      case ObligationType.marketing:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 44, 18  Кт 51 (через сч. 76)',
          legalBasis: 'План продвижения и маркетинговый договор',
          details:
              'Реклама, вывески, полиграфия и продвижение бренда пекарни. '
              'Оплата 1-го числа. Включает НДС 20% (50,00 Br).',
          categoryName: 'Аренда и услуги',
          categoryGroup: 'rent_services',
        );

      case ObligationType.maintenance:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 26, 18  Кт 51 (через сч. 76)',
          legalBasis: 'Регламент сервисного обслуживания',
          details:
              'Плановое ТО оборудования пекарни (печь, тестомес, расстойка). '
              'Срок: 20-е число. Включает НДС 20% (33,33 Br). Восстанавливает +5% ресурса.',
          categoryName: 'Аренда и услуги',
          categoryGroup: 'rent_services',
        );

      case ObligationType.loanAnnuity:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 67 (тело) + Дт 91.Проценты  Кт 51',
          legalBasis: 'Кредитный договор (14% годовых, аннуитет F171)',
          details:
              'Ежемесячный аннуитетный платёж по кредиту на открытие бизнеса (30 000 Br на 36 мес.). '
              'Тело долга уменьшает обязательства на сч. 67, проценты признаются расходами на сч. 91.',
          categoryName: 'Банковский кредит',
          categoryGroup: 'loan',
        );

      case ObligationType.supplierOrder:
        final matName = ob.metadata?['materialId'] ?? 'сырьё';
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 60  Кт 51',
          legalBasis: 'Договор поставки материальных запасов',
          details:
              'Оплата партии сырья ($matName) согласно условиям договора поставки. '
              'Включает стоимость сырья (Дт 10) и входящий НДС 20% (Дт 18).',
          categoryName: 'Поставщики сырья',
          categoryGroup: 'suppliers',
        );

      case ObligationType.custom:
        return CalendarPaymentMeta(
          obligation: ob,
          status: status,
          accountInfo: 'Дт 76  Кт 51',
          legalBasis: 'Хозяйственный договор / обязательство',
          details: ob.description,
          categoryName: 'Прочие платежи',
          categoryGroup: 'other',
        );
    }
  }
}

/// Нижняя панель подробной информации об обязательстве.
class PaymentDetailSheet extends StatelessWidget {
  final CalendarPaymentMeta meta;

  const PaymentDetailSheet({super.key, required this.meta});

  @override
  Widget build(BuildContext context) {
    final ob = meta.obligation;

    return AppBottomSheet(
      title: 'Детали платежа',
      subtitle: '${ob.description} · ${formatSimDate(ob.dueDate)}',
      primaryActionLabel: 'Закрыть',
      onPrimaryAction: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Статус и сумма
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatusPill(meta.status, ob),
                Text(
                  formatMoney(ob.originalAmount),
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // 2. Предупреждение о просрочке (если есть)
          if (meta.status == PaymentCalendarStatus.overdue) ...[
            StatusBanner(
              type: StatusBannerType.danger,
              title: 'Просрочено на ${ob.daysOverdue} дн.',
              message:
                  'Начислена пеня: ${formatMoney(ob.accumulatedPenalty)} (1/360 ставки рефинансирования НБРБ в день). '
                  '${ob.isMandatory ? "Обязательный платёж (§9): немедленно погасите для выхода из критического статуса!" : ""}',
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // 3. Параметры платежа
          SectionCard(
            title: 'Параметры обязательства',
            child: Column(
              children: [
                ValueRow(
                  label: 'Срок платежа',
                  value: formatSimDate(ob.dueDate),
                ),
                ValueRow(label: 'Категория', value: meta.categoryName),
                ValueRow(
                  label: 'Бухгалтерские проводки',
                  value: meta.accountInfo,
                ),
                ValueRow(label: 'Правовое основание', value: meta.legalBasis),
                ValueRow(
                  label: 'Очерёдность в РБ',
                  value: ob.isMandatory
                      ? '1–2 очередь (обязательный)'
                      : '3–4 очередь (договорной)',
                ),
                if (ob.paidAmount > Money.zero)
                  ValueRow(
                    label: 'Оплачено',
                    value: formatMoney(ob.paidAmount),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // 4. Описание и экономический смысл
          SectionCard(
            title: 'Экономический смысл',
            child: Text(
              meta.details,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildStatusPill(PaymentCalendarStatus status, Obligation ob) {
    switch (status) {
      case PaymentCalendarStatus.paid:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 16,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Оплачено',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );

      case PaymentCalendarStatus.today:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.infoLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.today, size: 16, color: AppColors.infoDark),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Сегодня',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.infoDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );

      case PaymentCalendarStatus.overdue:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.dangerLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: AppColors.dangerDark,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Просрочено (${ob.daysOverdue} дн.)',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.dangerDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );

      case PaymentCalendarStatus.scheduled:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: AppSpacing.borderRadiusSm,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.schedule,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'К оплате',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../engine/calendar.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/model/supply_rule.dart';
import '../../../engine/events/scheduled_effect_item.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран "История решений" (макет N09_decision_history).
class DecisionHistoryPage extends StatefulWidget {
  final bool embedded;

  const DecisionHistoryPage({super.key, this.embedded = false});

  @override
  State<DecisionHistoryPage> createState() => _DecisionHistoryPageState();
}

class _DecisionHistoryPageState extends State<DecisionHistoryPage> {
  int _selectedCategoryIndex =
      0; // 0 = Все, 1 = Цены, 2 = Производство, 3 = Финансы

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final sim = context.read<SimulationBloc>().simulation;
        final enterprise = sim?.enterprise;
        final businessName = 'Пекарня «Успех»';
        final allDecisions = sim?.decisions ?? const [];
        final eventHistory = sim?.eventsSystem.history ?? const [];

        // Стандартные начальные записи истории решений (включая стартовые параметры из пресета)
        final historyItems = _buildHistoryItems(
          allDecisions,
          eventHistory,
          enterprise?.currentDate,
        );

        // Фильтрация по категории
        final filteredItems = historyItems.where((item) {
          return switch (_selectedCategoryIndex) {
            1 => item.category == _DecisionCategory.pricing,
            2 => item.category == _DecisionCategory.production,
            3 => item.category == _DecisionCategory.finance,
            _ => true,
          };
        }).toList();

        final contentCol = Column(
          children: [
            // Фильтры
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ChipTabs(
                  items: const [
                    'Все решения',
                    'Цены',
                    'Производство',
                    'Финансы',
                  ],
                  selectedIndex: _selectedCategoryIndex,
                  onSelected: (idx) {
                    setState(() {
                      _selectedCategoryIndex = idx;
                    });
                  },
                ),
              ),
            ),

            // Список решений или EmptyState
            Expanded(
              child: filteredItems.isEmpty
                  ? const EmptyState(
                      icon: Icons.history,
                      title: 'Решений пока нет',
                      description:
                          'Здесь будет сохраняться хронология всех принятых управленческих решений и их результатов.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      itemCount: filteredItems.length,
                      itemBuilder: (context, index) {
                        final item = filteredItems[index];
                        final isFirst = index == 0;
                        final isLast = index == filteredItems.length - 1;

                        return _buildTimelineCard(item, isFirst, isLast);
                      },
                    ),
            ),
          ],
        );

        final body = SafeArea(
          child: isDesktopLayout(context)
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: contentCol,
                  ),
                )
              : contentCol,
        );

        if (widget.embedded) return body;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => _handleBack(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('История решений', style: AppTextStyles.titleMedium),
                Text(
                  businessName,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: const [
              Opacity(
                opacity: 0.0,
                child: SizedBox(
                  width: 0,
                  height: 0,
                  child: Text('N09_decision_history'),
                ),
              ),
            ],
          ),
          body: body,
        );
      },
    );
  }

  Widget _buildTimelineCard(
    _HistoryDisplayItem item,
    bool isFirst,
    bool isLast,
  ) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Левая колонка с иконкой и линией таймлайна
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.iconBgColor,
                  border: Border.all(
                    color: item.iconColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(item.icon, size: 18, color: item.iconColor),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppColors.cardBorder),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),

          // Карточка решения
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatSimDate(item.date),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.title,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Выбранный вариант',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        item.variant,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Бейдж эффекта/результата
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: item.isNegativeEffect
                              ? AppColors.dangerLight
                              : AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.effectDescription,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: item.isNegativeEffect
                                ? AppColors.danger
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      // Ссылка "Подробнее >"
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => _showDecisionDetail(context, item),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Подробнее ›',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDecisionDetail(BuildContext context, _HistoryDisplayItem item) {
    try {
      context.push('/analytics/history/detail', extra: item.toMap());
    } catch (_) {
      _showModalDetail(context, item);
    }
  }

  void _showModalDetail(BuildContext context, _HistoryDisplayItem item) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.title,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                Text(
                  formatSimDate(item.date),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const Divider(height: AppSpacing.md),
                const Text(
                  'Выбранное действие:',
                  style: AppTextStyles.labelSmall,
                ),
                Text(item.variant, style: AppTextStyles.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                const Text('Результат:', style: AppTextStyles.labelSmall),
                Text(item.effectDescription, style: AppTextStyles.bodyMedium),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Понятно'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<_HistoryDisplayItem> _buildHistoryItems(
    List<Decision> decisions,
    List<EventHistoryEntry> eventHistory,
    SimDate? currentDate,
  ) {
    final list = <_HistoryDisplayItem>[];

    // Добавляем реальные решения из симуляции
    for (final d in decisions) {
      final info = _formatDecision(d);
      list.add(
        _HistoryDisplayItem(
          date: d.date,
          title: info.title,
          variant: info.variant,
          effectDescription: info.effectDescription,
          category: info.category,
          icon: info.icon,
          iconColor: AppColors.primary,
          iconBgColor: AppColors.primaryLight,
          isNegativeEffect: false,
          lessonId: info.lessonId,
        ),
      );
    }

    // Добавляем решения по событиям
    for (final e in eventHistory) {
      final date =
          SimDate.tryParse(e.dateString) ??
          const SimDate(2026, 1, 1).addDays(e.dayIndex);
      final isSuccess = e.probabilisticSuccess;
      final outcomeText = isSuccess == null
          ? ''
          : (isSuccess ? ' (Успешный исход)' : ' (Неблагоприятный исход)');
      list.add(
        _HistoryDisplayItem(
          date: date,
          title: 'Событие: ${e.title}',
          variant: 'Вариант ${e.choiceId}$outcomeText',
          effectDescription: e.explanation,
          category: _DecisionCategory.other,
          icon: Icons.event_note_outlined,
          iconColor: isSuccess == false
              ? AppColors.danger
              : AppColors.warningDark,
          iconBgColor: isSuccess == false
              ? AppColors.dangerLight
              : AppColors.warningLight,
          isNegativeEffect: isSuccess == false,
        ),
      );
    }

    // Сортируем: сначала новые
    list.sort((a, b) => b.date.compareTo(a.date));

    // Если история пуста или для полноты обучающего контекста (макет N09)
    if (list.isEmpty) {
      list.add(
        const _HistoryDisplayItem(
          date: SimDate(2026, 1, 1),
          title: 'Открытие пекарни',
          variant: 'Применить стартовые параметры',
          effectDescription: 'Стартовый капитал 55 000 Br, кредит 30 000 Br',
          category: _DecisionCategory.finance,
          icon: Icons.store_mall_directory_outlined,
          iconColor: AppColors.primary,
          iconBgColor: AppColors.primaryLight,
          isNegativeEffect: false,
        ),
      );
    }

    return list;
  }

  _DecisionFormatInfo _formatDecision(Decision d) {
    return switch (d) {
      SetPrice() => _DecisionFormatInfo(
        title: 'Изменение цены',
        variant: '${_productName(d.productId)}: ${formatMoney(d.price)}',
        effectDescription: 'Новая отпускная цена с НДС вступила в силу',
        category: _DecisionCategory.pricing,
        icon: Icons.local_offer_outlined,
        lessonId: 'L03_price_elasticity',
      ),
      SetProductionPlan() => _DecisionFormatInfo(
        title: 'План производства',
        variant: '${_productName(d.productId)}: ${d.dailyQuantity} шт./день',
        effectDescription: 'Скорректирован суточный план выпечки',
        category: _DecisionCategory.production,
        icon: Icons.precision_manufacturing_outlined,
        lessonId: 'L01_cost_price',
      ),
      OrderMaterial() => _DecisionFormatInfo(
        title: 'Заказ сырья',
        variant:
            '${_materialName(d.materialId)}: ${d.quantity} ${_materialUnit(d.materialId)}',
        effectDescription: 'Заказ отправлен поставщику',
        category: _DecisionCategory.production,
        icon: Icons.inventory_2_outlined,
        lessonId: 'L05_working_capital',
      ),
      ToggleAutoOrder() => _DecisionFormatInfo(
        title: 'Автозаказ сырья',
        variant: d.isEnabled ? 'Включён' : 'Выключен',
        effectDescription: d.isEnabled
            ? 'Автоматический заказ сырья по точке заказа (ROP) активен'
            : 'Автозаказ отключён',
        category: _DecisionCategory.production,
        icon: Icons.sync_alt_outlined,
        lessonId: 'L05_working_capital',
      ),
      SetSupplyRule() => _DecisionFormatInfo(
        title: 'Настройка поставок',
        variant: switch (d.rule.mode) {
          SupplyMode.autoRop =>
            '${_materialName(d.rule.materialId)} (по точке заказа ROP)',
          SupplyMode.scheduled =>
            '${_materialName(d.rule.materialId)} (по графику раз в ${d.rule.intervalDays} дн.)',
          SupplyMode.manual => '${_materialName(d.rule.materialId)} (вручную)',
        },
        effectDescription: 'Изменено правило автоматической поставки сырья',
        category: _DecisionCategory.production,
        icon: Icons.local_shipping_outlined,
        lessonId: '3.3',
      ),
      HireEmployee() => _DecisionFormatInfo(
        title: 'Наём сотрудника',
        variant: '${d.position} (${formatMoney(d.monthlySalary)}/мес)',
        effectDescription: 'Сотрудник выйдет на работу через 7 дней',
        category: _DecisionCategory.production,
        icon: Icons.person_add_outlined,
        lessonId: 'L06_labor_payroll',
      ),
      FireEmployee() => _DecisionFormatInfo(
        title: 'Увольнение сотрудника',
        variant: 'Сотрудник ID: ${d.employeeId}',
        effectDescription: 'Выплачено выходное пособие в размере 1 оклада',
        category: _DecisionCategory.production,
        icon: Icons.person_remove_outlined,
        lessonId: 'L06_labor_payroll',
      ),
      RepairEquipment() => _DecisionFormatInfo(
        title: 'Ремонт / ТО оборудования',
        variant: 'Оборудование: ${_equipmentName(d.equipmentId)}',
        effectDescription:
            'Проведено обслуживание, ресурс оборудования продлён',
        category: _DecisionCategory.production,
        icon: Icons.build_outlined,
        lessonId: 'L04_fixed_assets',
      ),
      TakeLoan() => _DecisionFormatInfo(
        title: 'Получение кредита',
        variant:
            '${formatMoney(d.amount)}, ${d.termMonths} мес. (${(d.annualRateBp / 100).toStringAsFixed(1)}%)',
        effectDescription: 'Кредитные средства зачислены на счёт 51',
        category: _DecisionCategory.finance,
        icon: Icons.account_balance_outlined,
        lessonId: 'L08_liquidity',
      ),
      RepayLoanEarly() => _DecisionFormatInfo(
        title: 'Досрочное погашение кредита',
        variant: formatMoney(d.amount),
        effectDescription:
            'Основной долг уменьшен на ${formatMoney(d.amount)}, экономия на процентах',
        category: _DecisionCategory.finance,
        icon: Icons.payments_outlined,
        lessonId: 'L08_liquidity',
      ),
      ChangeSetting() => _DecisionFormatInfo(
        title: 'Изменение настройки',
        variant: '${d.path}: ${d.value}',
        effectDescription: 'Параметр модели обновлён',
        category: _DecisionCategory.other,
        icon: Icons.tune,
      ),
      ApplyAnticrisisDecision() => _DecisionFormatInfo(
        title: 'Антикризисная мера',
        variant: 'Мера: ${d.measureId}',
        effectDescription: 'Применено экстренное управленческое решение',
        category: _DecisionCategory.finance,
        icon: Icons.warning_amber_rounded,
        lessonId: 'L08_liquidity',
      ),
      SetEveningDiscount() => _DecisionFormatInfo(
        title: 'Вечерняя уценка',
        variant: d.discountPercent <= 0
            ? 'Отключена'
            : 'Скидка ${(d.discountPercent * 100).round()}% после 18:00',
        effectDescription: d.discountPercent <= 0
            ? 'Реализация по полной цене до конца дня'
            : 'Распродажа остатков вечером для снижения порчи',
        category: _DecisionCategory.pricing,
        icon: Icons.local_offer_outlined,
        lessonId: '7.1',
      ),
      BuyEquipment() => _DecisionFormatInfo(
        title: 'Покупка оборудования',
        variant: d.useLoan ? 'В инвест-кредит (36 мес.)' : 'Со счёта',
        effectDescription:
            'Вложения в ОС через сч. 08 → 01 (${d.catalogItemId})',
        category: _DecisionCategory.production,
        icon: Icons.precision_manufacturing_outlined,
        lessonId: 'L04',
      ),
      ExpandPremises() => _DecisionFormatInfo(
        title: 'Расширение / постройка помещения',
        variant: d.useLoan ? 'В инвест-кредит (60 мес.)' : 'Со счёта',
        effectDescription:
            'Увеличение площади, лимитов оборудования и персонала',
        category: _DecisionCategory.production,
        icon: Icons.domain_add_outlined,
        lessonId: 'L04',
      ),
      OpenBranch() => _DecisionFormatInfo(
        title: d.optionId == 'buyout_branch'
            ? 'Выкуп здания филиала'
            : 'Открытие филиала',
        variant: d.useLoan ? 'В инвест-кредит (60 мес.)' : 'Со счёта',
        effectDescription: d.optionId == 'buyout_branch'
            ? 'Перевод филиала в собственность (аренда → 0)'
            : 'Рост спроса, площади и лимитов сети',
        category: _DecisionCategory.production,
        icon: Icons.store_mall_directory_outlined,
        lessonId: 'L04',
      ),
    };
  }

  static String _productName(String id) {
    return switch (id) {
      'baton' => 'Батон нарезной',
      'bun' => 'Булочка с маком',
      'croissant' => 'Круассан',
      _ => id,
    };
  }

  static String _materialName(String id) {
    return switch (id) {
      'flour' => 'Мука пшеничная в/с',
      'sugar' => 'Сахар-песок',
      'butter' => 'Масло сливочное 82,5%',
      'yeast' => 'Дрожжи прессованные',
      'salt' => 'Соль поваренная',
      'packaging' => 'Пакеты упаковочные',
      _ => id,
    };
  }

  static String _materialUnit(String id) => id == 'packaging' ? 'шт.' : 'кг';

  static String _equipmentName(String id) {
    return switch (id) {
      'oven' || 'oven_deck' => 'Печь подовая',
      'mixer' => 'Тестомес спиральный',
      'proofer' => 'Шкаф расстоечный',
      'fridge' => 'Холодильный шкаф',
      _ => id,
    };
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.go(AppRoutePaths.analytics);
      } catch (_) {}
    }
  }
}

class _DecisionFormatInfo {
  final String title;
  final String variant;
  final String effectDescription;
  final _DecisionCategory category;
  final IconData icon;
  final String? lessonId;

  const _DecisionFormatInfo({
    required this.title,
    required this.variant,
    required this.effectDescription,
    required this.category,
    required this.icon,
    this.lessonId,
  });
}

enum _DecisionCategory { pricing, production, finance, other }

class _HistoryDisplayItem {
  final SimDate date;
  final String title;
  final String variant;
  final String effectDescription;
  final _DecisionCategory category;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final bool isNegativeEffect;
  final String? lessonId;

  const _HistoryDisplayItem({
    required this.date,
    required this.title,
    required this.variant,
    required this.effectDescription,
    required this.category,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.isNegativeEffect,
    this.lessonId,
  });

  Map<String, dynamic> toMap() => {
    'date': date,
    'title': title,
    'variant': variant,
    'effectDescription': effectDescription,
    'isNegative': isNegativeEffect,
    'lessonId': lessonId,
  };
}

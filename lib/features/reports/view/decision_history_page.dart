import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../engine/calendar.dart';
import '../../../engine/decisions/decision.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран "История решений" (макет N09_decision_history).
class DecisionHistoryPage extends StatefulWidget {
  const DecisionHistoryPage({super.key});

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

        // Стандартные начальные записи истории решений (включая стартовые параметры из пресета)
        final historyItems = _buildHistoryItems(
          allDecisions,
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
          body: SafeArea(
            child: Column(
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
            ),
          ),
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
    SimDate? currentDate,
  ) {
    final list = <_HistoryDisplayItem>[];

    // Добавляем реальные решения из симуляции
    for (final d in decisions.reversed) {
      list.add(
        _HistoryDisplayItem(
          date: d.date,
          title: d.runtimeType.toString(),
          variant: d.toString(),
          effectDescription: 'Решение утверждено и вступило в силу',
          category: _categoryForDecision(d),
          icon: _iconForDecision(d),
          iconColor: AppColors.primary,
          iconBgColor: AppColors.primaryLight,
          isNegativeEffect: false,
        ),
      );
    }

    // Если история пуста или для полноты обучающего контекста (макет N09)
    if (list.isEmpty) {
      list.add(
        const _HistoryDisplayItem(
          date: SimDate(2026, 1, 1),
          title: 'Открытие пекарни',
          variant: 'Применить стартовые параметры',
          effectDescription: '• Стартовый капитал 55 000 Br',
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

  _DecisionCategory _categoryForDecision(Decision d) {
    return switch (d) {
      SetPrice() => _DecisionCategory.pricing,
      SetProductionPlan() => _DecisionCategory.production,
      OrderMaterial() || ToggleAutoOrder() => _DecisionCategory.production,
      TakeLoan() || RepayLoanEarly() => _DecisionCategory.finance,
      _ => _DecisionCategory.other,
    };
  }

  IconData _iconForDecision(Decision d) {
    return switch (d) {
      SetPrice() => Icons.local_offer_outlined,
      SetProductionPlan() => Icons.precision_manufacturing_outlined,
      OrderMaterial() || ToggleAutoOrder() => Icons.inventory_2_outlined,
      TakeLoan() || RepayLoanEarly() => Icons.account_balance_outlined,
      HireEmployee() || FireEmployee() => Icons.people_outline,
      _ => Icons.tune,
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
  });
}

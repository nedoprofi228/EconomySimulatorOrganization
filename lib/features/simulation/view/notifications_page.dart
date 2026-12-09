import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../engine/reports/business_pulse.dart';
import '../bloc/simulation_bloc.dart';

/// Экран «Уведомления» (макет N13_notifications).
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  int _selectedFilterIndex = 0;

  static const _filters = [
    'Все',
    'Предупреждения',
    'События',
    'Последствия',
    'Платежи',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Уведомления', style: AppTextStyles.titleLarge),
            Text(
              'Пекарня «Успех»',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: BlocBuilder<SimulationBloc, SimulationState>(
        builder: (context, state) {
          final isDesktop = isDesktopLayout(context);
          final view = state.view;
          final dateStr = view != null
              ? formatSimDate(view.date)
              : (isDesktop ? 'Симуляция не запущена' : '15 апреля 2026');

          // На ПК показываем только фактические уведомления без макетных заглушек
          final notifications = isDesktop
              ? _generateDesktopRealNotifications(view)
              : _generateNotifications(view);
          final filtered = _filterNotifications(
            notifications,
            _selectedFilterIndex,
          );

          final list = ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: [
              // Фильтр-чипы
              ChipTabs(
                items: _filters,
                selectedIndex: _selectedFilterIndex,
                onSelected: (index) {
                  setState(() {
                    _selectedFilterIndex = index;
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // Шапка даты
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        dateStr,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Виртуальная дата',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Список карточек
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Center(
                    child: Text(
                      isDesktop && view != null
                          ? 'Активных уведомлений в этой категории нет — показатели в норме'
                          : 'Нет уведомлений в этой категории',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (n) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.xs,
                    ),
                    child: _NotificationCard(data: n),
                  ),
                ),
            ],
          );

          if (isDesktop) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: list,
              ),
            );
          }
          return list;
        },
      ),
    );
  }

  List<_NotificationData> _generateNotifications(SimView? view) {
    final list = <_NotificationData>[];

    // Предупреждения
    if (view != null && view.warnings.isNotEmpty) {
      for (final w in view.warnings) {
        list.add(
          _NotificationData(
            category: 'Предупреждение',
            time: view.timeOfDay,
            title: w,
            body: 'Требуется внимание руководителя предприятия.',
            icon: Icons.warning_amber_rounded,
            iconColor: AppColors.warning,
            iconBgColor: AppColors.warningLight,
            hasUnreadDot: true,
            filterCategory: 'Предупреждения',
          ),
        );
      }
    } else {
      list.add(
        const _NotificationData(
          category: 'Предупреждение',
          time: '14:30',
          title: 'Возможен кассовый разрыв',
          body: '27 апреля денег может не хватить на 1 240 Br.',
          icon: Icons.warning_amber_rounded,
          iconColor: AppColors.warning,
          iconBgColor: AppColors.warningLight,
          hasUnreadDot: true,
          filterCategory: 'Предупреждения',
        ),
      );
    }

    // События
    if (view?.activeEvent != null) {
      list.add(
        _NotificationData(
          category: 'Событие',
          time: view!.timeOfDay,
          title: view.activeEvent!.title,
          body: view.activeEvent!.description,
          icon: Icons.bolt,
          iconColor: AppColors.primary,
          iconBgColor: AppColors.primaryLight,
          hasUnreadDot: true,
          filterCategory: 'События',
        ),
      );
    } else {
      list.add(
        const _NotificationData(
          category: 'Событие',
          time: '14:30',
          title: 'Подорожание муки',
          body: 'Цена вырастет с 1,15 до 1,50 Br/кг.',
          icon: Icons.bolt,
          iconColor: AppColors.primary,
          iconBgColor: AppColors.primaryLight,
          hasUnreadDot: true,
          filterCategory: 'События',
        ),
      );
    }

    // Последствия
    list.add(
      const _NotificationData(
        category: 'Отложенное последствие',
        time: '14:30',
        title: 'Новая цена после исчерпания запасов',
        body: 'По текущему плану муки хватит на 4 дня.',
        icon: Icons.access_time,
        iconColor: AppColors.info,
        iconBgColor: AppColors.infoLight,
        filterCategory: 'Последствия',
      ),
    );

    // Платежи
    list.add(
      const _NotificationData(
        category: 'Напоминание о платеже',
        time: '15 апр.',
        title: 'Аванс сотрудникам',
        body: '20 апреля · 4 560 Br',
        icon: Icons.calendar_today_outlined,
        iconColor: AppColors.primary,
        iconBgColor: AppColors.primaryLight,
        filterCategory: 'Платежи',
      ),
    );

    list.add(
      const _NotificationData(
        category: 'Напоминание о платеже',
        time: '15 апр.',
        title: 'НДС за I квартал',
        body: 'До 22 апреля · оценка 4 029,68 Br',
        icon: Icons.receipt_long,
        iconColor: AppColors.primary,
        iconBgColor: AppColors.primaryLight,
        filterCategory: 'Платежи',
      ),
    );

    return list;
  }

  List<_NotificationData> _generateDesktopRealNotifications(SimView? view) {
    if (view == null) return const [];
    final list = <_NotificationData>[];

    for (final w in view.warnings) {
      list.add(
        _NotificationData(
          category: 'Предупреждение',
          time: view.timeOfDay,
          title: w,
          body: 'Требуется внимание руководителя предприятия.',
          icon: Icons.warning_amber_rounded,
          iconColor: AppColors.warning,
          iconBgColor: AppColors.warningLight,
          hasUnreadDot: true,
          filterCategory: 'Предупреждения',
        ),
      );
    }

    if (view.activeEvent != null) {
      list.add(
        _NotificationData(
          category: 'Событие',
          time: view.timeOfDay,
          title: view.activeEvent!.title,
          body: view.activeEvent!.description,
          icon: Icons.bolt,
          iconColor: AppColors.primary,
          iconBgColor: AppColors.primaryLight,
          hasUnreadDot: true,
          filterCategory: 'События',
        ),
      );
    }

    for (final s in view.pulseSignals) {
      final isWarn = s.severity != PulseSeverity.info;
      list.add(
        _NotificationData(
          category: s.role,
          time: view.timeOfDay,
          title: 'Сигнал: ${s.role}',
          body: s.message,
          icon: s.severity == PulseSeverity.danger
              ? Icons.error_outline_rounded
              : (isWarn
                    ? Icons.warning_amber_rounded
                    : Icons.info_outline_rounded),
          iconColor: s.severity == PulseSeverity.danger
              ? AppColors.danger
              : (isWarn ? AppColors.warning : AppColors.info),
          iconBgColor: s.severity == PulseSeverity.danger
              ? AppColors.dangerLight
              : (isWarn ? AppColors.warningLight : AppColors.infoLight),
          hasUnreadDot: isWarn,
          filterCategory: isWarn ? 'Предупреждения' : 'Последствия',
        ),
      );
    }

    for (final p in view.upcomingPaymentItems.take(5)) {
      list.add(
        _NotificationData(
          category: p.isOverdue ? 'Просроченный платёж' : 'Ближайший платёж',
          time: formatSimDateShort(p.dueDate),
          title: p.title,
          body:
              '${formatSimDate(p.dueDate)} · ${formatMoney(p.amount, showKopecks: false)}',
          icon: Icons.calendar_today_outlined,
          iconColor: p.isOverdue ? AppColors.danger : AppColors.primary,
          iconBgColor: p.isOverdue
              ? AppColors.dangerLight
              : AppColors.primaryLight,
          hasUnreadDot: p.isOverdue,
          filterCategory: 'Платежи',
        ),
      );
    }

    for (final op in view.recentFeed.take(4)) {
      list.add(
        _NotificationData(
          category: 'Операция',
          time: formatSimDateShort(op.date),
          title: op.title,
          body:
              '${op.description} · ${formatMoney(op.amount, showKopecks: true)}',
          icon: Icons.receipt_long_outlined,
          iconColor: AppColors.info,
          iconBgColor: AppColors.infoLight,
          filterCategory: 'Последствия',
        ),
      );
    }

    return list;
  }

  List<_NotificationData> _filterNotifications(
    List<_NotificationData> items,
    int filterIndex,
  ) {
    if (filterIndex == 0) return items;
    final cat = _filters[filterIndex];
    return items.where((i) => i.filterCategory == cat).toList();
  }
}

class _NotificationData {
  final String category;
  final String time;
  final String title;
  final String body;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final bool hasUnreadDot;
  final String filterCategory;

  const _NotificationData({
    required this.category,
    required this.time,
    required this.title,
    required this.body,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    this.hasUnreadDot = false,
    required this.filterCategory,
  });
}

class _NotificationCard extends StatelessWidget {
  final _NotificationData data;

  const _NotificationCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Иконка
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: data.iconBgColor,
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: Icon(data.icon, color: data.iconColor, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),

            // Контент
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          data.category,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Row(
                        children: [
                          Text(
                            data.time,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          if (data.hasUnreadDot) ...[
                            const SizedBox(width: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.title,
                    style: AppTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.body,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

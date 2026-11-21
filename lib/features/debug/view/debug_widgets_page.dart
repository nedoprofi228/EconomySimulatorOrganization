import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/widgets.dart';

/// Interactive showcase screen for all reusable UI components (Task T03).
///
/// Available at route `/debug/widgets`.
class DebugWidgetsPage extends StatefulWidget {
  /// Creates the debug widgets showcase page.
  const DebugWidgetsPage({super.key});

  @override
  State<DebugWidgetsPage> createState() => _DebugWidgetsPageState();
}

class _DebugWidgetsPageState extends State<DebugWidgetsPage> {
  // ChipTabs state
  final List<String> _chipCategories = const [
    'Все',
    'Сырьё',
    'Товары',
    'Персонал',
    'Оборудование',
  ];
  int _selectedChipIndex = 0;

  // SegmentedTabs state
  final List<String> _reportSegments = const ['ОПиУ', 'ДДС', 'Баланс'];
  int _selectedSegmentIndex = 0;

  // Stepper state
  double _priceRubles = 2.50;
  int _staffCount = 3;

  // Banner close simulation
  bool _showClosableBanner = true;

  // Empty state simulation
  bool _emptyStateActionTriggered = false;

  void _showTestBottomSheet() {
    AppBottomSheet.show<void>(
      context: context,
      title: 'Нанять сотрудника',
      subtitle: 'Пекарня «Успех» · 15 апреля 2026',
      primaryActionLabel: '+ Нанять',
      onPrimaryAction: () {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Сотрудник успешно нанят')),
        );
      },
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusBanner(
            type: StatusBannerType.info,
            message: 'Ставка взносов ФСЗН в Республике Беларусь: 34%',
          ),
          SizedBox(height: AppSpacing.md),
          ValueRow(label: 'Должность', value: 'Пекарь 4-го разряда'),
          ValueRow(label: 'Месячный оклад', value: '1 200,00 Br'),
          ValueRow(label: 'Взносы ФСЗН (34%)', value: '408,00 Br'),
          Divider(color: AppColors.divider, height: 16),
          ValueRow(
            label: 'Итого затрат в месяц',
            value: '1 608,00 Br',
            isEmphasized: true,
            isHighlighted: true,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const PageHeader(
        title: 'Витрина виджетов',
        subtitle: 'T03 · Библиотека UI-компонентов',
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // 1. PageHeader Section
            SectionCard(
              title: '1. PageHeader (Шапка экрана)',
              subtitle: 'Примеры конфигураций верхней панели',
              child: Column(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: const PageHeader(
                      title: 'Панель предприятия',
                      subtitle: 'Корневой экран (без кнопки «Назад»)',
                      showBackButton: false,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: PageHeader(
                      title: 'Управление ценами',
                      subtitle: 'С кнопкой действия справа',
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.primary,
                        ),
                        onPressed: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 2. KpiCard Section
            SectionCard(
              title: '2. KpiCard (Ключевые показатели)',
              subtitle: 'Карточки метрик дашборда и аналитики',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: KpiCard(
                          title: 'Выручка за месяц',
                          value: '1 250 000,00 Br',
                          subtitle: 'Апрель 2026',
                          icon: Icons.payments_outlined,
                          trend: KpiTrend.up,
                          trendLabel: '+12,5%',
                          status: KpiStatus.positive,
                          onTap: () {},
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: KpiCard(
                          title: 'Чистая прибыль',
                          value: '-4 500,00 Br',
                          subtitle: 'Май, на 17 число',
                          icon: Icons.trending_down_rounded,
                          trend: KpiTrend.down,
                          trendLabel: '-8,3%',
                          status: KpiStatus.negative,
                          onTap: () {},
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Row(
                    children: [
                      Expanded(
                        child: KpiCard(
                          title: 'Рентабельность продаж',
                          value: '18,4%',
                          subtitle: 'План: 20,0%',
                          icon: Icons.pie_chart_outline_rounded,
                          trend: KpiTrend.neutral,
                          trendLabel: '0,0%',
                          status: KpiStatus.normal,
                        ),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: KpiCard(
                          title: 'Ожидаемый остаток',
                          value: '85 000,00 Br',
                          subtitle: 'Конец месяца',
                          icon: Icons.account_balance_wallet_outlined,
                          status: KpiStatus.warning,
                          badge: ForecastBadge.forecast(isCompact: true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 3. SectionCard Section
            SectionCard(
              title: '3. SectionCard (Карточка раздела)',
              subtitle: 'С разделителем, действием в шапке и подвалом',
              divider: true,
              trailing: TextButton(
                onPressed: () {},
                child: const Text('Все параметры'),
              ),
              caption: 'Оценка модели, не гарантия фактических результатов',
              child: const Text(
                'Внутри SectionCard может располагаться произвольный контент: '
                'таблицы показателей, формы управления, списки или графики.',
                style: AppTextStyles.bodyMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 4. ChipTabs & SegmentedTabs Section
            SectionCard(
              title: '4. ChipTabs & SegmentedTabs',
              subtitle: 'Компоненты переключения вкладок и категорий',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ChipTabs (горизонтальный скролл):',
                    style: AppTextStyles.labelMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ChipTabs(
                    items: _chipCategories,
                    selectedIndex: _selectedChipIndex,
                    onSelected: (index) =>
                        setState(() => _selectedChipIndex = index),
                    padding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Выбран чип: ${_chipCategories[_selectedChipIndex]}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'SegmentedTabs (равноширокие сегменты):',
                    style: AppTextStyles.labelMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SegmentedTabs(
                    items: _reportSegments,
                    selectedIndex: _selectedSegmentIndex,
                    onSelected: (index) =>
                        setState(() => _selectedSegmentIndex = index),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Выбран сегмент: ${_reportSegments[_selectedSegmentIndex]}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 5. StatusBanner Section
            SectionCard(
              title: '5. StatusBanner (Статусные баннеры)',
              subtitle: '4 семантических типа с иконками и действиями',
              child: Column(
                children: [
                  const StatusBanner(
                    type: StatusBannerType.info,
                    title: 'Информация',
                    message:
                        'Плановое техническое обслуживание печи запланировано на 20 апреля.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const StatusBanner(
                    type: StatusBannerType.warning,
                    title: 'Предупреждение',
                    message:
                        'Остаток муки высшего сорта ниже 3-дневной нормы производства.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const StatusBanner(
                    type: StatusBannerType.danger,
                    title: 'Критический кассовый разрыв',
                    message:
                        'Недостаточно средств на расчетном счёте для выплаты аванса.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const StatusBanner(
                    type: StatusBannerType.success,
                    title: 'Решение принято',
                    message:
                        'Кредитная линия на 30 000 Br успешно открыта под 14% годовых.',
                  ),
                  if (_showClosableBanner) ...[
                    const SizedBox(height: AppSpacing.sm),
                    StatusBanner(
                      type: StatusBannerType.info,
                      message:
                          'Баннер с действием и возможностью закрытия крестиком.',
                      actionLabel: 'Подробнее о ставках >',
                      onAction: () {},
                      onClose: () =>
                          setState(() => _showClosableBanner = false),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 6. ForecastBadge Section
            const SectionCard(
              title: '6. ForecastBadge (Бейджи прогноза и факта)',
              subtitle:
                  'Обязательная маркировка моделирования (SCREENS.md §53)',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  ForecastBadge.forecast(showDisclaimer: true),
                  ForecastBadge.forecast(isCompact: true),
                  ForecastBadge.fact(),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 7. ValueRow Section
            const SectionCard(
              title: '7. ValueRow (Строки значений и дельты)',
              subtitle: 'Поддержка предпросмотра «было → станет»',
              child: Column(
                children: [
                  ValueRow(label: 'Постоянные расходы', value: '4 200,00 Br'),
                  ValueRow(
                    label: 'Цена батона',
                    previousValue: '2,50 Br',
                    newValue: '2,80 Br',
                    delta: '+0,30 Br',
                    isDeltaPositive: true,
                  ),
                  ValueRow(
                    label: 'Остаток на расчетном счёте',
                    value: '8 100,00 Br',
                    delta: '-900,00 Br',
                    isDeltaPositive: false,
                  ),
                  ValueRow(
                    label: 'Итого прибыль (с подсветкой)',
                    value: '3 550,00 Br',
                    isEmphasized: true,
                    isHighlighted: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 8. MoneyText Section
            SectionCard(
              title: '8. MoneyText (Денежный текст)',
              subtitle: 'Форматирование в копейках и рублях с разрядами',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ValueRow(
                    label: 'Крупная сумма (копейки)',
                    trailing: MoneyText(
                      125000000,
                      style: AppTextStyles.metricMedium,
                    ),
                  ),
                  ValueRow(
                    label: 'Конструктор от рублей (.rubles)',
                    trailing: MoneyText.rubles(
                      2450.75,
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                  const ValueRow(
                    label: 'Отрицательная сумма (colorize)',
                    trailing: MoneyText(
                      -41000,
                      colorize: true,
                      style: AppTextStyles.labelLarge,
                    ),
                  ),
                  const ValueRow(
                    label: 'Положительная сумма (showSign)',
                    trailing: MoneyText(
                      85000,
                      showSign: true,
                      colorize: true,
                      style: AppTextStyles.labelLarge,
                    ),
                  ),
                  const ValueRow(
                    label: 'Без копеек (showKopecks: false)',
                    trailing: MoneyText(12500050, showKopecks: false),
                  ),
                  const ValueRow(
                    label: 'Кастомный символ валюты (BYN)',
                    trailing: MoneyText(50000, symbol: 'BYN'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 9. StepperField Section
            SectionCard(
              title: '9. StepperField (Числовые степперы)',
              subtitle: 'Интерактивные степперы с валидацией границ',
              child: Column(
                children: [
                  StepperField(
                    key: const Key('showcase_stepper_price'),
                    label: 'Цена батона нарезного',
                    value: _priceRubles,
                    min: 1.00,
                    max: 5.00,
                    step: 0.10,
                    unit: 'Br',
                    onChanged: (val) =>
                        setState(() => _priceRubles = val.toDouble()),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  StepperField(
                    key: const Key('showcase_stepper_staff'),
                    label: 'Количество пекарей в смене',
                    value: _staffCount,
                    min: 1,
                    max: 10,
                    step: 1,
                    unit: 'чел.',
                    onChanged: (val) =>
                        setState(() => _staffCount = val.toInt()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 10. AppBottomSheet Section
            SectionCard(
              title: '10. AppBottomSheet (Модальный лист)',
              subtitle: 'Стандартизированный диалог операционных действий',
              child: Center(
                child: FilledButton.icon(
                  key: const Key('open_bottom_sheet_button'),
                  icon: const Icon(Icons.open_in_browser_rounded),
                  label: const Text('Открыть тестовый Bottom Sheet'),
                  onPressed: _showTestBottomSheet,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 11. EmptyState Section
            SectionCard(
              title: '11. EmptyState (Пустые состояния)',
              subtitle: 'Полноразмерный и компактный варианты',
              child: Column(
                children: [
                  EmptyState(
                    title: 'Нет активных заказов сырья',
                    description:
                        'Оформите заказ муки или дрожжей у поставщика, чтобы начать производство.',
                    icon: Icons.inbox_outlined,
                    actionLabel: _emptyStateActionTriggered
                        ? 'Заказ оформлен!'
                        : 'Создать первый заказ',
                    onAction: () =>
                        setState(() => _emptyStateActionTriggered = true),
                  ),
                  const Divider(color: AppColors.divider, height: 24),
                  const EmptyState(
                    title: 'Ничего не найдено',
                    description: 'Попробуйте изменить параметры фильтрации.',
                    icon: Icons.search_off_rounded,
                    compact: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 12. Interactive Sandbox
            SectionCard(
              title: '12. Интерактивная песочница',
              subtitle: 'Связка: Stepper → ValueRow → KpiCard → Forecast',
              trailing: const ForecastBadge.forecast(),
              child: Column(
                children: [
                  ValueRow(
                    label: 'Цена реализации (управляется степпером #9)',
                    previousValue: '2,50 Br',
                    newValue:
                        '${_priceRubles.toStringAsFixed(2).replaceAll('.', ',')} Br',
                    delta:
                        '${(_priceRubles - 2.50) >= 0 ? '+' : ''}${(_priceRubles - 2.50).toStringAsFixed(2).replaceAll('.', ',')} Br',
                    isDeltaPositive: _priceRubles >= 2.50,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  KpiCard(
                    title: 'Прогнозная выручка (спрос: 1 000 шт.)',
                    value:
                        '${(_priceRubles * 1000).toStringAsFixed(2).replaceAll('.', ',')} Br',
                    subtitle: 'Расчётная выручка при текущей цене',
                    icon: Icons.analytics_outlined,
                    trend: _priceRubles >= 2.50 ? KpiTrend.up : KpiTrend.down,
                    trendLabel:
                        '${((_priceRubles - 2.50) / 2.50 * 100).toStringAsFixed(1)}%',
                    status: _priceRubles >= 2.50
                        ? KpiStatus.positive
                        : KpiStatus.warning,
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

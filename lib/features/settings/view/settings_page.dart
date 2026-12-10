import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/ui_scale.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/reset_progress_dialog.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/money.dart';
import '../../../engine/settings/sim_settings.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран «Настройки модели и симуляции» (макет N11_settings.png, ECONOMIC_MODEL.md §10).
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SimSettings? _idleSettings;
  // Секция «Налоги» по макету N11 открыта по умолчанию.
  final Set<String> _expandedSections = {'Налоги'};

  @override
  void initState() {
    super.initState();
    _loadIdleSettings();
  }

  Future<void> _loadIdleSettings() async {
    final storage = context.read<SimulationBloc>().saveStorage;
    final json = await storage.loadSettings();
    if (json != null && mounted) {
      setState(() {
        _idleSettings = SimSettings.fromJson(json);
      });
    }
  }

  SimSettings _getEffectiveSettings(SimulationBloc bloc) {
    if (bloc.simulation != null) {
      return bloc.simulation!.enterprise.settings;
    }
    return _idleSettings ?? SimSettings.defaults();
  }

  void _onSettingChanged(String path, dynamic value) {
    final bloc = context.read<SimulationBloc>();
    final sim = bloc.simulation;

    if (sim != null) {
      final decision = ChangeSetting(
        date: sim.currentDate,
        path: path,
        value: value,
      );
      bloc.add(DecisionSubmitted(decision));

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Параметр обновлён. Вступит в силу со следующего дня.'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      // Режим простоя — сохраняем настройки в SaveStorage
      final current = _getEffectiveSettings(bloc);
      final updated = current.toJson();
      // Точечное обновление словаря
      final parts = path.split('.');
      if (parts.length == 2) {
        final sec = Map<String, dynamic>.from(
          updated[parts[0]] as Map<String, dynamic>? ?? {},
        );
        sec[parts[1]] = value is Money ? value.kopecks : value;
        updated[parts[0]] = sec;
      }
      final newSettings = SimSettings.fromJson(updated);
      setState(() => _idleSettings = newSettings);
      bloc.saveStorage.saveSettings(updated);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Настройки сохранены для новой игры.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _toggleSection(String title) {
    setState(() {
      if (_expandedSections.contains(title)) {
        _expandedSections.remove(title);
      } else {
        _expandedSections.add(title);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<SimulationBloc>();
    final settings = _getEffectiveSettings(bloc);
    final isDesktop = isDesktopLayout(context);
    final canPop = Navigator.of(context).canPop();
    final scaleController = UiScaleScope.maybeOf(context);

    final column = Column(
      children: [
        PageHeader(
          title: 'Настройки',
          subtitle: 'Параметры учебной модели',
          onBackPressed: (!isDesktop && canPop) ? () => context.pop() : null,
        ),
        const SizedBox(height: AppSpacing.md),

        // Предупреждающий баннер (§10)
        _buildWarningBanner(),
        const SizedBox(height: AppSpacing.md),

        // Секции настроек
        if (scaleController != null) ...[
          _buildSectionCard(
            title: 'Интерфейс и масштаб',
            icon: Icons.zoom_in_outlined,
            child: _buildInterfaceScaleSection(context, scaleController),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        _buildSectionCard(
          title: 'Время',
          icon: Icons.schedule_rounded,
          child: _buildTimeSection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Симуляция',
          icon: Icons.tune_rounded,
          child: _buildSimulationSection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Валюта',
          icon: Icons.savings_outlined,
          child: _buildCurrencySection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Налоги',
          icon: Icons.receipt_long_outlined,
          child: _buildTaxSection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Зарплата и ФОТ',
          icon: Icons.people_outline_rounded,
          child: _buildPayrollSection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Амортизация',
          icon: Icons.build_outlined,
          child: _buildDepreciationSection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Учёт',
          icon: Icons.article_outlined,
          child: _buildAccountingSection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Финансы',
          icon: Icons.account_balance_outlined,
          child: _buildFinanceSection(settings),
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildSectionCard(
          title: 'Кризис',
          icon: Icons.shield_outlined,
          child: _buildCrisisSection(settings),
        ),
        const SizedBox(height: AppSpacing.md),

        _buildResetProgressCard(),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: isDesktop
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: column,
                  ),
                )
              : column,
        ),
      ),
    );
  }

  Widget _buildInterfaceScaleSection(
    BuildContext context,
    UiScaleController controller,
  ) {
    final currentEff = (controller.currentEffectiveScale * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Масштаб экрана', style: AppTextStyles.bodyMedium),
            ),
            Text(
              controller.isAuto ? 'Авто ($currentEff%)' : '$currentEff%',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final preset in UiScaleController.presets)
              ChoiceChip(
                key: Key(
                  'settings_scale_${preset == null ? 'auto' : (preset * 100).round()}',
                ),
                label: Text(UiScaleController.formatLabel(preset)),
                selected: controller.manualScale == preset,
                onSelected: (_) => controller.setManualScale(preset),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'На широких экранах режим «Авто» пропорционально увеличивает интерфейс. '
          'Также работают горячие клавиши Ctrl++ / Ctrl− / Ctrl+0.',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Future<void> _onResetProgressPressed() async {
    final reset = await confirmAndResetAllProgress(context);
    if (reset && mounted) {
      setState(() => _idleSettings = null);
    }
  }

  Widget _buildResetProgressCard() {
    return Card(
      key: const Key('settings_reset_progress_card'),
      elevation: 0,
      color: AppColors.dangerLight.withValues(alpha: 0.55),
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 560;
            final infoRow = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.12),
                    borderRadius: AppSpacing.borderRadiusSm,
                  ),
                  child: const Icon(
                    Icons.restart_alt_rounded,
                    color: AppColors.danger,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Сброс прогресса',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.dangerDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Удаляет все сохранения, активную симуляцию, прогресс книги и возвращает настройки по умолчанию.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final resetButton = FilledButton.icon(
              key: const Key('settings_reset_progress_btn'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: _onResetProgressPressed,
              icon: const Icon(Icons.delete_forever_outlined, size: 18),
              label: const Text('Сбросить прогресс'),
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  infoRow,
                  const SizedBox(height: AppSpacing.md),
                  resetButton,
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: infoRow),
                const SizedBox(width: AppSpacing.md),
                resetButton,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildWarningBanner() {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.warningLight.withValues(alpha: 0.35),
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.warning,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Изменение во время игры действует со следующего дня и записывается в историю решений.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    final isExpanded = _expandedSections.contains(title);

    return Card(
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _toggleSection(title),
            borderRadius: isExpanded
                ? const BorderRadius.vertical(
                    top: Radius.circular(AppSpacing.radiusMd),
                  )
                : AppSpacing.borderRadiusMd,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14.0,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Icon(icon, color: AppColors.primaryDark, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(title, style: AppTextStyles.titleMedium),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(padding: AppSpacing.cardPadding, child: child),
          ],
        ],
      ),
    );
  }

  // 1. Время
  Widget _buildTimeSection(SimSettings settings) {
    return Column(
      children: [
        _buildEditableRow(
          label: 'Длительность дня при ×1',
          value: '${settings.time.dayDurationSeconds} с',
          onTap: () => _showNumberEditDialog(
            title: 'Длительность дня',
            path: 'time.dayDurationSeconds',
            initialDisplayValue: settings.time.dayDurationSeconds,
            min: 1,
            max: 30,
            isInteger: true,
            suffix: 'с',
            onSaveValue: (val) => val.toInt(),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildSwitchRow(
          label: 'Автопауза на событиях',
          value: settings.time.pauseOnEvents,
          onChanged: (val) => _onSettingChanged('time.pauseOnEvents', val),
        ),
        _buildSwitchRow(
          label: 'Автопауза при кассовом разрыве',
          value: settings.time.pauseOnCashGap,
          onChanged: (val) => _onSettingChanged('time.pauseOnCashGap', val),
        ),
        _buildSwitchRow(
          label: 'Автопауза при просрочках',
          value: settings.time.pauseOnOverdue,
          onChanged: (val) => _onSettingChanged('time.pauseOnOverdue', val),
        ),
        _buildSwitchRow(
          label: 'Восстанавливать скорость после решения',
          value: settings.time.restoreSpeedAfterDecision,
          onChanged: (val) =>
              _onSettingChanged('time.restoreSpeedAfterDecision', val),
        ),
      ],
    );
  }

  // 2. Симуляция
  Widget _buildSimulationSection(SimSettings settings) {
    return Column(
      children: [
        _buildRow(
          label: 'Сид случайных чисел',
          valueWidget: Text(
            '${settings.simulation.seed ?? 42}',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Шум спроса',
          value: '${(settings.simulation.demandNoise * 100).round()}%',
          onTap: () => _showNumberEditDialog(
            title: 'Шум спроса',
            path: 'simulation.demandNoise',
            initialDisplayValue: (settings.simulation.demandNoise * 100)
                .round(),
            min: 0,
            max: 20,
            isInteger: true,
            suffix: '%',
            onSaveValue: (val) => (val / 100.0),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Частота событий',
          value: '×${settings.simulation.eventFrequency.toStringAsFixed(1)}',
          onTap: () => _showNumberEditDialog(
            title: 'Частота событий',
            path: 'simulation.eventFrequency',
            initialDisplayValue: settings.simulation.eventFrequency,
            min: 0.0,
            max: 3.0,
            isInteger: false,
            suffix: '×',
            onSaveValue: (val) => val.toDouble(),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Инфляция закупочных цен',
          value:
              '${(settings.simulation.purchaseInflationYearly * 100).toStringAsFixed(1)}% / год',
          onTap: () => _showNumberEditDialog(
            title: 'Инфляция закупочных цен',
            path: 'simulation.purchaseInflationYearly',
            initialDisplayValue:
                settings.simulation.purchaseInflationYearly * 100,
            min: 0.0,
            max: 25.0,
            isInteger: false,
            suffix: '%',
            onSaveValue: (val) => (val / 100.0),
          ),
        ),
      ],
    );
  }

  // 3. Валюта
  Widget _buildCurrencySection(SimSettings settings) {
    final current = settings.currency.symbol;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Символ валюты', style: AppTextStyles.bodyMedium),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'Br', label: Text('Br')),
            ButtonSegment(value: 'BYN', label: Text('BYN')),
            ButtonSegment(value: 'руб.', label: Text('руб.')),
          ],
          selected: {current},
          onSelectionChanged: (set) {
            defaultCurrencySymbol = set.first;
            _onSettingChanged('currency.symbol', set.first);
          },
        ),
      ],
    );
  }

  // 4. Налоги (по макету N11 + поддержка ОСН / УСН 6% РБ)
  Widget _buildTaxSection(SimSettings settings) {
    final isUsn = settings.tax.isUsn;
    final isVatEnabled = settings.tax.isVatEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Налоговый режим: ОСН или УСН
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('Налоговый режим', style: AppTextStyles.titleMedium),
            ),
            SegmentedButton<String>(
              key: const Key('settings_tax_system_segment'),
              segments: const [
                ButtonSegment(value: 'general', label: Text('ОСН')),
                ButtonSegment(value: 'usn', label: Text('УСН')),
              ],
              selected: {settings.tax.taxSystem},
              onSelectionChanged: (sel) {
                _onSettingChanged('tax.taxSystem', sel.first);
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        if (isUsn) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: AppSpacing.borderRadiusSm,
              border: Border.all(color: AppColors.primaryLight),
            ),
            child: Text(
              'Упрощённая система налогообложения (РБ): НДС не исчисляется '
              '(входной НДС включается в стоимость), налог на прибыль заменяется '
              'квартальным налогом от валовой выручки.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: () => _showNumberEditDialog(
              title: 'Ставка налога при УСН',
              path: 'tax.usnRateBp',
              initialDisplayValue: settings.tax.usnRateBp / 100.0,
              min: 1,
              max: 20,
              isInteger: false,
              suffix: '%',
              onSaveValue: (val) => (val * 100).round(),
            ),
            borderRadius: AppSpacing.borderRadiusSm,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Ставка УСН (от выручки)',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildRateChip(
                        '${(settings.tax.usnRateBp / 100).toStringAsFixed(settings.tax.usnRateBp % 100 == 0 ? 0 : 1)}%',
                        isSelected: true,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildEditableRow(
            label: 'День уплаты налога (после квартала)',
            value: '${settings.tax.vatPaymentDay}-е число',
            onTap: () => _showNumberEditDialog(
              title: 'День уплаты налога УСН',
              path: 'tax.vatPaymentDay',
              initialDisplayValue: settings.tax.vatPaymentDay,
              min: 1,
              max: 28,
              isInteger: true,
              onSaveValue: (val) => val.toInt(),
            ),
          ),
        ] else ...[
          // НДС переключатель
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text('НДС', style: AppTextStyles.titleMedium),
              ),
              Row(
                children: [
                  Text(
                    isVatEnabled ? 'Включён' : 'Выключен',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isVatEnabled
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Switch(
                    value: isVatEnabled,
                    onChanged: (val) =>
                        _onSettingChanged('tax.isVatEnabled', val),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Ставки НДС
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text('Ставки НДС', style: AppTextStyles.bodyMedium),
              ),
              Row(
                children: [
                  _buildRateChip(
                    '${(settings.tax.vatRateReducedBp / 100).round()}%',
                    isSelected: isVatEnabled,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildRateChip(
                    '${(settings.tax.vatRateStandardBp / 100).round()}%',
                    isSelected: isVatEnabled,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Период и день уплаты
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Отчётный период',
                      style: AppTextStyles.labelSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.cardBorder),
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<bool>(
                          value: settings.tax.vatPeriodQuarter,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: true,
                              child: Text(
                                'Квартал',
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                            DropdownMenuItem(
                              value: false,
                              child: Text(
                                'Месяц',
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              _onSettingChanged('tax.vatPeriodQuarter', val);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('День уплаты', style: AppTextStyles.labelSmall),
                    const SizedBox(height: AppSpacing.xs),
                    InkWell(
                      onTap: () => _showNumberEditDialog(
                        title: 'День уплаты НДС',
                        path: 'tax.vatPaymentDay',
                        initialDisplayValue: settings.tax.vatPaymentDay,
                        min: 1,
                        max: 28,
                        isInteger: true,
                        onSaveValue: (val) => val.toInt(),
                      ),
                      borderRadius: AppSpacing.borderRadiusSm,
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: AppSpacing.borderRadiusSm,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${settings.tax.vatPaymentDay}',
                              style: AppTextStyles.bodyMedium,
                            ),
                            const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Налог на прибыль
          InkWell(
            onTap: () => _showNumberEditDialog(
              title: 'Ставка налога на прибыль',
              path: 'tax.incomeTaxRateBp',
              initialDisplayValue: (settings.tax.incomeTaxRateBp / 100).round(),
              min: 0,
              max: 50,
              isInteger: true,
              suffix: '%',
              onSaveValue: (val) => (val * 100).round(),
            ),
            borderRadius: AppSpacing.borderRadiusSm,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Налог на прибыль',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildRateChip(
                        '${(settings.tax.incomeTaxRateBp / 100).round()}%',
                        isSelected: true,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildSwitchRow(
            label: 'Перенос убытков прошлых лет',
            value: settings.tax.lossCarryforward,
            onChanged: (val) => _onSettingChanged('tax.lossCarryforward', val),
          ),
        ],
      ],
    );
  }

  // 5. Зарплата и ФОТ
  Widget _buildPayrollSection(SimSettings settings) {
    return Column(
      children: [
        _buildEditableRow(
          label: 'День аванса',
          value: '${settings.payroll.advanceDay}-е число',
          onTap: () => _showNumberEditDialog(
            title: 'День выплаты аванса',
            path: 'payroll.advanceDay',
            initialDisplayValue: settings.payroll.advanceDay,
            min: 1,
            max: 28,
            isInteger: true,
            onSaveValue: (val) => val.toInt(),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Доля аванса',
          value: '${(settings.payroll.advanceShare * 100).round()}%',
          onTap: () => _showNumberEditDialog(
            title: 'Доля аванса от оклада',
            path: 'payroll.advanceShare',
            initialDisplayValue: (settings.payroll.advanceShare * 100).round(),
            min: 10,
            max: 60,
            isInteger: true,
            suffix: '%',
            onSaveValue: (val) => (val / 100.0),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'День окончательного расчёта',
          value: '${settings.payroll.settlementDay}-е число',
          onTap: () => _showNumberEditDialog(
            title: 'День расчёта по зарплате',
            path: 'payroll.settlementDay',
            initialDisplayValue: settings.payroll.settlementDay,
            min: 1,
            max: 28,
            isInteger: true,
            onSaveValue: (val) => val.toInt(),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Ночные / Праздничные',
          valueWidget: Text(
            '+${(settings.payroll.nightShiftBonus * 100).round()}% / ×${settings.payroll.holidayMultiplier.toInt()}',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Подоходный налог (шкала)',
          valueWidget: const Text(
            '13% / 25% / 30%',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'ФСЗН / Белгосстрах',
          valueWidget: const Text(
            '34% + 1% / 0,6%',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Минимальная зарплата (МЗП)',
          value: formatMoney(settings.payroll.minSalary),
          onTap: () => _showNumberEditDialog(
            title: 'Минимальная заработная плата',
            path: 'payroll.minSalary',
            initialDisplayValue: settings.payroll.minSalary.kopecks ~/ 100,
            min: 100,
            max: 5000,
            isInteger: true,
            suffix: 'Br',
            onSaveValue: (val) => Money((val * 100).round()),
          ),
        ),
      ],
    );
  }

  // 6. Амортизация
  Widget _buildDepreciationSection(SimSettings settings) {
    String methodLabel(String m) {
      switch (m) {
        case 'linear':
          return 'Линейный';
        case 'syd':
          return 'Сумма чисел лет (СЧЛ)';
        case 'declining_balance':
          return 'Уменьшаемого остатка';
        case 'productive':
          return 'Производительный';
        default:
          return m;
      }
    }

    return Column(
      children: [
        _buildRow(
          label: 'Порог основных средств',
          valueWidget: Text(
            formatMoney(settings.depreciation.fixedAssetThreshold),
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Метод по умолчанию',
          value: methodLabel(settings.depreciation.defaultMethod),
          onTap: () => _showChoiceDialog<String>(
            title: 'Метод амортизации',
            path: 'depreciation.defaultMethod',
            currentValue: settings.depreciation.defaultMethod,
            options: const [
              ('linear', 'Линейный'),
              ('syd', 'Сумма чисел лет (СЧЛ)'),
              ('declining_balance', 'Уменьшаемого остатка'),
              ('productive', 'Производительный'),
            ],
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Коэффициент ускорения (Куск)',
          value: settings.depreciation.acceleratedCoefficient.toStringAsFixed(
            1,
          ),
          onTap: () => _showNumberEditDialog(
            title: 'Коэффициент ускорения (Куск)',
            path: 'depreciation.acceleratedCoefficient',
            initialDisplayValue: settings.depreciation.acceleratedCoefficient,
            min: 1.0,
            max: 3.0,
            isInteger: false,
            onSaveValue: (val) => val.toDouble(),
          ),
        ),
      ],
    );
  }

  // 7. Учёт
  Widget _buildAccountingSection(SimSettings settings) {
    return const Column(
      children: [
        _StaticRow(
          label: 'Оценка запасов',
          value: 'По средней себестоимости (FIFO — этап 2)',
        ),
        Divider(height: AppSpacing.lg),
        _StaticRow(
          label: 'Калькуляция затрат',
          value: 'Директ-костинг (переменные на сч. 43)',
        ),
      ],
    );
  }

  // 8. Финансы
  Widget _buildFinanceSection(SimSettings settings) {
    return Column(
      children: [
        _buildEditableRow(
          label: 'Ставка рефинансирования НБ РБ',
          value:
              '${(settings.finance.refinancingRate * 100).toStringAsFixed(2)}%',
          onTap: () => _showNumberEditDialog(
            title: 'Ставка рефинансирования',
            path: 'finance.refinancingRate',
            initialDisplayValue: settings.finance.refinancingRate * 100,
            min: 1.0,
            max: 50.0,
            isInteger: false,
            suffix: '%',
            onSaveValue: (val) => (val / 100.0),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Лимит овердрафта',
          value: formatMoney(settings.finance.overdraftLimit),
          onTap: () => _showNumberEditDialog(
            title: 'Лимит овердрафта',
            path: 'finance.overdraftLimit',
            initialDisplayValue: settings.finance.overdraftLimit.kopecks ~/ 100,
            min: 0,
            max: 100000,
            isInteger: true,
            suffix: 'Br',
            onSaveValue: (val) => Money((val * 100).round()),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Ставка по овердрафту',
          value: '${(settings.finance.overdraftRate * 100).round()}% годовых',
          onTap: () => _showNumberEditDialog(
            title: 'Ставка по овердрафту',
            path: 'finance.overdraftRate',
            initialDisplayValue: (settings.finance.overdraftRate * 100).round(),
            min: 0,
            max: 60,
            isInteger: true,
            suffix: '%',
            onSaveValue: (val) => (val / 100.0),
          ),
        ),
      ],
    );
  }

  // 9. Кризис
  Widget _buildCrisisSection(SimSettings settings) {
    return Column(
      children: [
        _buildEditableRow(
          label: 'Дней просрочки до краха',
          value: '${settings.crisis.daysOverdueBeforeCrash} дней',
          onTap: () => _showNumberEditDialog(
            title: 'Дней просрочки до краха',
            path: 'crisis.daysOverdueBeforeCrash',
            initialDisplayValue: settings.crisis.daysOverdueBeforeCrash,
            min: 1,
            max: 365,
            isInteger: true,
            suffix: 'дн',
            onSaveValue: (val) => val.toInt(),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildEditableRow(
          label: 'Порог суммы неплатёжеспособности',
          value: formatMoney(settings.crisis.overdueThresholdAmount),
          onTap: () => _showNumberEditDialog(
            title: 'Порог неплатёжеспособности',
            path: 'crisis.overdueThresholdAmount',
            initialDisplayValue:
                settings.crisis.overdueThresholdAmount.kopecks ~/ 100,
            min: 1000,
            max: 1000000,
            isInteger: true,
            suffix: 'Br',
            onSaveValue: (val) => Money((val * 100).round()),
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Пеня за каждый день',
          valueWidget: const Text(
            '1/360 ставки рефинансирования',
            style: AppTextStyles.labelMedium,
          ),
        ),
      ],
    );
  }

  Widget _buildEditableRow({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.borderRadiusSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNumberEditDialog({
    required String title,
    required String path,
    required num initialDisplayValue,
    required dynamic Function(num enteredValue) onSaveValue,
    num? min,
    num? max,
    bool isInteger = false,
    String? suffix,
  }) async {
    final controller = TextEditingController(
      text: isInteger
          ? initialDisplayValue.round().toString()
          : (initialDisplayValue == initialDisplayValue.roundToDouble()
                ? initialDisplayValue.round().toString()
                : initialDisplayValue.toString()),
    );
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title, style: AppTextStyles.titleMedium),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: !isInteger,
                ),
                autofocus: true,
                decoration: InputDecoration(
                  suffixText: suffix,
                  errorText: errorText,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                final text = controller.text.trim().replaceAll(',', '.');
                final parsed = isInteger
                    ? int.tryParse(text)
                    : double.tryParse(text);
                if (parsed == null) {
                  setDialogState(() => errorText = 'Введите корректное число');
                  return;
                }
                if (min != null && parsed < min) {
                  setDialogState(() => errorText = 'Минимум: $min');
                  return;
                }
                if (max != null && parsed > max) {
                  setDialogState(() => errorText = 'Максимум: $max');
                  return;
                }
                Navigator.of(ctx).pop();
                _onSettingChanged(path, onSaveValue(parsed));
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showChoiceDialog<T>({
    required String title,
    required String path,
    required T currentValue,
    required List<(T, String)> options,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title, style: AppTextStyles.titleMedium),
        children: options.map((opt) {
          final isSelected = opt.$1 == currentValue;
          return SimpleDialogOption(
            onPressed: () {
              Navigator.of(ctx).pop();
              _onSettingChanged(path, opt.$1);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  opt.$2,
                  style: isSelected
                      ? AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        )
                      : AppTextStyles.bodyMedium,
                ),
                if (isSelected)
                  const Icon(Icons.check, color: AppColors.primary, size: 18),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRow({required String label, required Widget valueWidget}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
        valueWidget,
      ],
    );
  }

  Widget _buildSwitchRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }

  Widget _buildRateChip(String text, {required bool isSelected}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryLight : AppColors.cardBorder,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Text(
        text,
        style: AppTextStyles.labelMedium.copyWith(
          color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StaticRow extends StatelessWidget {
  final String label;
  final String value;

  const _StaticRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodyMedium),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyles.labelMedium,
          ),
        ),
      ],
    );
  }
}

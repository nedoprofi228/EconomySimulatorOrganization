import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/page_header.dart';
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

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            children: [
              PageHeader(
                title: 'Настройки',
                subtitle: 'Параметры учебной модели',
                onBackPressed: () => context.pop(),
              ),
              const SizedBox(height: AppSpacing.md),

              // Предупреждающий баннер (§10)
              _buildWarningBanner(),
              const SizedBox(height: AppSpacing.md),

              // Секции настроек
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
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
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
        _buildRow(
          label: 'Длительность дня при ×1',
          valueWidget: Text(
            '${settings.time.dayDurationSeconds} с',
            style: AppTextStyles.labelMedium,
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
        _buildRow(
          label: 'Шум спроса',
          valueWidget: Text(
            '${(settings.simulation.demandNoise * 100).round()}%',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Частота событий',
          valueWidget: Text(
            '×${settings.simulation.eventFrequency.toStringAsFixed(1)}',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Инфляция закупочных цен',
          valueWidget: Text(
            '${(settings.simulation.purchaseInflationYearly * 100).toStringAsFixed(1)}% / год',
            style: AppTextStyles.labelMedium,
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
            _onSettingChanged('currency.symbol', set.first);
          },
        ),
      ],
    );
  }

  // 4. Налоги (по макету N11)
  Widget _buildTaxSection(SimSettings settings) {
    final isVatEnabled = settings.tax.isVatEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // НДС переключатель
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('НДС', style: AppTextStyles.titleMedium),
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
            const Text('Ставки НДС', style: AppTextStyles.bodyMedium),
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
                  Container(
                    height: 48,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.cardBorder),
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Text(
                      '${settings.tax.vatPaymentDay}',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Налог на прибыль
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Налог на прибыль', style: AppTextStyles.bodyMedium),
            _buildRateChip(
              '${(settings.tax.incomeTaxRateBp / 100).round()}%',
              isSelected: true,
            ),
          ],
        ),
      ],
    );
  }

  // 5. Зарплата и ФОТ
  Widget _buildPayrollSection(SimSettings settings) {
    return Column(
      children: [
        _buildRow(
          label: 'Выплата аванса',
          valueWidget: Text(
            '${settings.payroll.advanceDay}-е число (${(settings.payroll.advanceShare * 100).round()}%)',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Окончательный расчёт',
          valueWidget: Text(
            '${settings.payroll.settlementDay}-е число',
            style: AppTextStyles.labelMedium,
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
        _buildRow(
          label: 'Минимальная зарплата',
          valueWidget: Text(
            formatMoney(settings.payroll.minSalary),
            style: AppTextStyles.labelMedium,
          ),
        ),
      ],
    );
  }

  // 6. Амортизация
  Widget _buildDepreciationSection(SimSettings settings) {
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
        _buildRow(
          label: 'Метод по умолчанию',
          valueWidget: const Text('Линейный', style: AppTextStyles.labelMedium),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Коэффициент ускорения (Куск)',
          valueWidget: Text(
            settings.depreciation.acceleratedCoefficient.toStringAsFixed(1),
            style: AppTextStyles.labelMedium,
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
        _buildRow(
          label: 'Ставка рефинансирования НБ РБ',
          valueWidget: Text(
            '${(settings.finance.refinancingRate * 100).toStringAsFixed(2)}%',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Лимит овердрафта',
          valueWidget: Text(
            formatMoney(settings.finance.overdraftLimit),
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Ставка по овердрафту',
          valueWidget: Text(
            '${(settings.finance.overdraftRate * 100).round()}% годовых',
            style: AppTextStyles.labelMedium,
          ),
        ),
      ],
    );
  }

  // 9. Кризис
  Widget _buildCrisisSection(SimSettings settings) {
    return Column(
      children: [
        _buildRow(
          label: 'Дней просрочки до краха',
          valueWidget: Text(
            '${settings.crisis.daysOverdueBeforeCrash} дней',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        _buildRow(
          label: 'Порог суммы неплатёжеспособности',
          valueWidget: Text(
            formatMoney(settings.crisis.overdueThresholdAmount),
            style: AppTextStyles.labelMedium,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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

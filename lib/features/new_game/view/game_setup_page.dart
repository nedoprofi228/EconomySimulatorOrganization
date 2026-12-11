import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/page_header.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/enterprises_catalog.dart';
import '../../../engine/settings/sim_settings.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/new_game_cubit.dart';

/// Экран настройки стартовых параметров бизнеса (макет N01_game_setup.png).
class GameSetupPage extends StatelessWidget {
  final NewGameCubit? cubit;
  final String? initialBusinessId;

  const GameSetupPage({super.key, this.cubit, this.initialBusinessId});

  @override
  Widget build(BuildContext context) {
    final external = cubit;
    if (external != null && !external.isClosed) {
      return BlocProvider.value(value: external, child: const _GameSetupView());
    }
    final businessId =
        initialBusinessId ?? external?.state.selectedBusinessId ?? 'bakery';
    return BlocProvider(
      create: (context) => NewGameCubit(initialBusinessId: businessId),
      child: const _GameSetupView(),
    );
  }
}

class _GameSetupView extends StatelessWidget {
  const _GameSetupView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<NewGameCubit>();
    final state = cubit.state;
    final preset = EnterprisesCatalog.presetById(state.selectedBusinessId);
    final businessIcon = switch (preset.industry) {
      'furniture' => Icons.chair_rounded,
      'textile' => Icons.checkroom_rounded,
      _ => Icons.bakery_dining_rounded,
    };

    return Scaffold(
      appBar: PageHeader(
        title: 'Стартовые параметры',
        subtitle: 'Новая симуляция',
        onBackPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutePaths.chooseBusiness);
          }
        },
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Карточка предприятия
            Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Icon(
                        businessIcon,
                        color: AppColors.primaryDark,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Предприятие',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            preset.enterpriseName,
                            style: AppTextStyles.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            preset.location,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Дата старта
            _SetupParamCard(
              icon: Icons.calendar_today_rounded,
              title: 'Дата старта',
              value: formatSimDate(state.startDate),
            ),
            const SizedBox(height: AppSpacing.md),

            // Стартовый капитал
            _SetupParamCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Стартовый капитал',
              subtitle: 'Вклад собственника',
              value: formatMoney(state.initialCapital, kopecks: false),
            ),
            const SizedBox(height: AppSpacing.md),

            // Кредит
            _SetupParamCard(
              icon: Icons.account_balance_outlined,
              title: 'Кредит',
              subtitle:
                  '${(state.loanAnnualRate * 100).toInt()}% годовых · ${state.loanTermMonths} месяцев',
              value: formatMoney(state.loanAmount, kopecks: false),
            ),
            const SizedBox(height: AppSpacing.md),

            // Розничные цены
            Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Розничные цены',
                      style: AppTextStyles.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (var i = 0; i < preset.products.length; i++) ...[
                      if (i > 0) const Divider(height: AppSpacing.md),
                      _PriceStepperRow(
                        name: switch (preset.products[i].id) {
                          'baton' => 'Батон',
                          'bun' => 'Булочка с маком',
                          'croissant' => 'Круассан',
                          _ => preset.products[i].name,
                        },
                        price:
                            state.retailPrices[preset.products[i].id] ??
                            preset.products[i].retailPriceWithVat,
                        basePrice: preset.products[i].retailPriceWithVat,
                        onChanged: (p) =>
                            cubit.updatePrice(preset.products[i].id, p),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Штат
            _SetupParamCard(
              icon: Icons.people_outline_rounded,
              title: 'Штат',
              subtitle:
                  'ФОТ ${formatMoney(state.monthlyPayroll, kopecks: false)} в месяц',
              value: '${state.employeeCount} сотрудников',
            ),
            const SizedBox(height: AppSpacing.md),

            // Зерно генератора (seed)
            InkWell(
              onTap: () => _showSeedDialog(context, cubit, state.seed),
              borderRadius: AppSpacing.borderRadiusMd,
              child: _SetupParamCard(
                icon: Icons.tune_rounded,
                title: 'Зерно генератора (seed)',
                subtitle: 'Фиксированное для повторения сценария',
                value: '${state.seed}',
                trailing: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Нижние кнопки управления
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    key: const Key('game_setup_reset_button'),
                    onPressed: () => cubit.resetToDefaults(),
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('По умолчанию'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    key: const Key('game_setup_start_button'),
                    onPressed: () async {
                      final preset = cubit.buildPreset();
                      final simBloc = context.read<SimulationBloc>();
                      SimSettings? savedSettings;
                      try {
                        final json = await simBloc.saveStorage.loadSettings();
                        if (json != null) {
                          savedSettings = SimSettings.fromJson(json);
                        }
                      } catch (_) {}

                      simBloc.add(
                        GameStarted(
                          preset: preset,
                          settings: savedSettings,
                          seed: state.seed,
                        ),
                      );
                      if (context.mounted) {
                        context.go(AppRoutePaths.simulator);
                      }
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Начать симуляцию'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSeedDialog(
    BuildContext context,
    NewGameCubit cubit,
    int currentSeed,
  ) {
    final controller = TextEditingController(text: '$currentSeed');
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Зерно генератора (seed)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Числовое значение seed',
            hintText: '20260101',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed > 0) {
                cubit.setSeed(parsed);
              }
              Navigator.of(dialogCtx).pop();
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}

class _SetupParamCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String value;
  final Widget? trailing;

  const _SetupParamCard({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primaryDark, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.bodyMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Text(
              value,
              style: AppTextStyles.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.xs),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _PriceStepperRow extends StatelessWidget {
  final String name;
  final Money price;
  final Money basePrice;
  final ValueChanged<Money> onChanged;

  const _PriceStepperRow({
    required this.name,
    required this.price,
    required this.basePrice,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isLargePrice = basePrice.kopecks >= 5000;
    final stepKopecks = isLargePrice ? 500 : 10;
    final minKopecks = isLargePrice ? (basePrice.kopecks * 0.5).round() : 50;
    final maxKopecks = isLargePrice ? (basePrice.kopecks * 2.0).round() : 2000;

    return Row(
      children: [
        Expanded(child: Text(name, style: AppTextStyles.bodyMedium)),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline, size: 22),
          color: AppColors.textSecondary,
          onPressed: price.kopecks > minKopecks
              ? () => onChanged(
                  Money(
                    (price.kopecks - stepKopecks).clamp(minKopecks, maxKopecks),
                  ),
                )
              : null,
        ),
        SizedBox(
          width: 92,
          child: Text(
            formatMoney(price, showKopecks: !isLargePrice),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline, size: 22),
          color: AppColors.primary,
          onPressed: price.kopecks < maxKopecks
              ? () => onChanged(
                  Money(
                    (price.kopecks + stepKopecks).clamp(minKopecks, maxKopecks),
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

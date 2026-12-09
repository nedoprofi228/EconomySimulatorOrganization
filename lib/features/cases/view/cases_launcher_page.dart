import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../engine/cases/case_definition.dart';
import '../../../engine/cases/cases_catalog.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран выбора и запуска учебных кейсов (`/cases`).
/// Полноценный 2×2 запускатор по макету `desktop_06_cases_launcher.jpg` расширяется в D12.
class CasesLauncherPage extends StatelessWidget {
  const CasesLauncherPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cases = CasesCatalog.all;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Учебные кейсы', style: AppTextStyles.displayMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Выберите сценарий с проверяемыми показателями эффективности '
                'или перейдите к свободной лаборатории.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final c in cases) ...[
                _CaseSummaryCard(
                  caseDef: c,
                  onStart: () {
                    context.read<SimulationBloc>().add(
                      CaseStarted(caseDefinition: c),
                    );
                    context.go(AppRoutePaths.simulator);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CaseSummaryCard extends StatelessWidget {
  const _CaseSummaryCard({required this.caseDef, required this.onStart});

  final CaseDefinition caseDef;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(caseDef.title, style: AppTextStyles.titleLarge),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: AppSpacing.borderRadiusPill,
                  ),
                  child: Text(
                    '${caseDef.difficultyBadge} · ${caseDef.durationMonths} мес.',
                    style: AppTextStyles.badge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              caseDef.description,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: Key('start_case_${caseDef.id}'),
                onPressed: onStart,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Запустить кейс'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

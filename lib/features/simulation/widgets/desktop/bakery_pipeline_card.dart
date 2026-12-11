import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../engine/reports/bakery_pipeline.dart';
import '../../bloc/simulation_bloc.dart';

/// Интерактивный 4-этапный конвейер пекарни для ПК-дашборда (`desktop_01_dashboard.jpg`).
class BakeryPipelineCard extends StatelessWidget {
  const BakeryPipelineCard({required this.pipeline, super.key});

  final BakeryPipelineSnapshot pipeline;

  @override
  Widget build(BuildContext context) {
    final anyDanger = pipeline.stages.any(
      (s) => s.status == PipelineStageStatus.danger,
    );
    final anyWarning = pipeline.stages.any(
      (s) => s.status == PipelineStageStatus.warning,
    );
    final overallLabel = anyDanger
        ? 'Ограничение'
        : anyWarning
        ? 'Внимание'
        : 'В работе';
    final overallBg = anyDanger
        ? AppColors.dangerLight
        : anyWarning
        ? AppColors.warningLight
        : AppColors.primaryLight;
    final overallFg = anyDanger
        ? AppColors.dangerDark
        : anyWarning
        ? AppColors.warningDark
        : AppColors.primaryDark;

    SimulationBloc? simBloc;
    try {
      simBloc = context.read<SimulationBloc>();
    } catch (_) {
      simBloc = null;
    }
    final industry =
        simBloc?.simulation?.enterprise.preset.industry ?? 'bakery';
    final pipelineTitle = industry == 'bakery'
        ? 'Конвейер пекарни · Сегодня'
        : 'Конвейер производства · Сегодня';

    return Card(
      key: const Key('desktop_bakery_pipeline_card'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(pipelineTitle, style: AppTextStyles.titleLarge),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: overallBg,
                    borderRadius: AppSpacing.borderRadiusPill,
                  ),
                  child: Text(
                    overallLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: overallFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              pipeline.bottleneckHint,
              style: AppTextStyles.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _PipelineStageBox(
                      key: const Key('pipeline_stage_supply'),
                      stage: pipeline.supply,
                      onTap: () => context.go(pipeline.supply.route),
                    ),
                  ),
                  const _StageArrow(),
                  Expanded(
                    child: _CapacityStageBox(
                      key: const Key('pipeline_stage_capacity'),
                      pipeline: pipeline,
                      onTap: () => context.go(pipeline.capacity.route),
                    ),
                  ),
                  const _StageArrow(),
                  Expanded(
                    child: _PipelineStageBox(
                      key: const Key('pipeline_stage_production'),
                      stage: pipeline.production,
                      onTap: () => context.go(pipeline.production.route),
                    ),
                  ),
                  const _StageArrow(),
                  Expanded(
                    child: _PipelineStageBox(
                      key: const Key('pipeline_stage_sales'),
                      stage: pipeline.sales,
                      onTap: () => context.go(pipeline.sales.route),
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

class _StageArrow extends StatelessWidget {
  const _StageArrow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Center(
        child: Icon(
          Icons.arrow_forward_rounded,
          size: 16,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _StageContainer extends StatefulWidget {
  const _StageContainer({
    required this.onTap,
    required this.status,
    required this.child,
  });

  final VoidCallback onTap;
  final PipelineStageStatus status;
  final Widget child;

  @override
  State<_StageContainer> createState() => _StageContainerState();
}

class _StageContainerState extends State<_StageContainer> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = _hovered
        ? AppColors.primary
        : switch (widget.status) {
            PipelineStageStatus.danger => AppColors.danger.withValues(
              alpha: 0.45,
            ),
            PipelineStageStatus.warning => AppColors.warning.withValues(
              alpha: 0.45,
            ),
            PipelineStageStatus.ok => AppColors.cardBorder,
          };

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: AppSpacing.borderRadiusMd,
        child: Container(
          constraints: const BoxConstraints(minHeight: 112),
          padding: AppSpacing.cardPaddingCompact,
          decoration: BoxDecoration(
            color: _hovered ? AppColors.primarySurface : AppColors.background,
            borderRadius: AppSpacing.borderRadiusMd,
            border: Border.all(color: borderColor, width: 1),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _PipelineStageBox extends StatelessWidget {
  const _PipelineStageBox({
    required this.stage,
    required this.onTap,
    super.key,
  });

  final PipelineStageSnapshot stage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _StageContainer(
      onTap: onTap,
      status: stage.status,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stage.title,
                style: AppTextStyles.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                stage.headline,
                style: AppTextStyles.tabularMedium.copyWith(fontSize: 13.5),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (stage.detail.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  stage.detail,
                  style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _StageStatusPill(status: stage.status, label: stage.statusLabel),
        ],
      ),
    );
  }
}

class _CapacityStageBox extends StatelessWidget {
  const _CapacityStageBox({
    required this.pipeline,
    required this.onTap,
    super.key,
  });

  final BakeryPipelineSnapshot pipeline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    SimulationBloc? simBloc;
    try {
      simBloc = context.read<SimulationBloc>();
    } catch (_) {
      simBloc = null;
    }
    final industry =
        simBloc?.simulation?.enterprise.preset.industry ?? 'bakery';
    final machineName = industry == 'bakery'
        ? 'Печь'
        : (industry == 'furniture' ? 'Станки' : 'Линии');
    final workersName = industry == 'bakery'
        ? 'Пекари'
        : (industry == 'furniture' ? 'Столяры' : 'Швеи');
    final salesRoleName = industry == 'bakery' ? 'Кассиры' : 'Продажи';

    final stage = pipeline.capacity;
    final ovenPct = (pipeline.ovenUtilization * 100.0).round();
    final laborPct = (pipeline.laborUtilization * 100.0).round();
    final condPct = (pipeline.ovenCondition * 100.0).round();
    final ovenRatio = pipeline.ovenUtilization.clamp(0.0, 1.0);
    final laborRatio = pipeline.laborUtilization.clamp(0.0, 1.0);

    return _StageContainer(
      onTap: onTap,
      status: stage.status,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stage.title,
                style: AppTextStyles.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              _MiniBarRow(
                label: '$machineName $ovenPct% (сост. $condPct%)',
                progress: ovenRatio,
                color: ovenPct > 100 || pipeline.ovenCondition < 0.70
                    ? AppColors.warning
                    : AppColors.primary,
              ),
              const SizedBox(height: 6),
              _MiniBarRow(
                label: '$workersName $laborPct%',
                progress: laborRatio,
                color: laborPct > 95 ? AppColors.warning : AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '$salesRoleName ${pipeline.activeCashiers}/${pipeline.totalCashiers}',
            style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MiniBarRow extends StatelessWidget {
  const _MiniBarRow({
    required this.label,
    required this.progress,
    required this.color,
  });

  final String label;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 11,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: AppSpacing.borderRadiusPill,
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor: AppColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _StageStatusPill extends StatelessWidget {
  const _StageStatusPill({required this.status, required this.label});

  final PipelineStageStatus status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      PipelineStageStatus.ok => (AppColors.primaryLight, AppColors.primaryDark),
      PipelineStageStatus.warning => (
        AppColors.warningLight,
        AppColors.warningDark,
      ),
      PipelineStageStatus.danger => (
        AppColors.dangerLight,
        AppColors.dangerDark,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppSpacing.borderRadiusPill,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

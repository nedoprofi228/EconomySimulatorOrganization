import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/storage/save_storage.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/reset_progress_dialog.dart';
import '../../../engine/calendar.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран «Управление сохранениями» (макет N12_saves.png, ARCHITECTURE.md §3, §4).
class SavesPage extends StatefulWidget {
  const SavesPage({super.key});

  @override
  State<SavesPage> createState() => _SavesPageState();
}

class _SavesPageState extends State<SavesPage> {
  Map<String, SimulationSave> _saves = {};
  bool _isLoading = true;
  bool _isFetchingSaves = false;
  bool? _autosaveOverride;

  @override
  void initState() {
    super.initState();
    _loadSaves();
  }

  Future<void> _loadSaves() async {
    if (_isFetchingSaves) return;
    _isFetchingSaves = true;
    try {
      final storage = context.read<SimulationBloc>().saveStorage;
      final all = await storage.getAllSaves();
      if (mounted) {
        setState(() {
          _saves = all;
          _isLoading = false;
        });
      }
    } finally {
      _isFetchingSaves = false;
    }
  }

  Future<void> _onLoadSave(String slot) async {
    final bloc = context.read<SimulationBloc>();
    final isRunning = bloc.state.status == SimulationStatus.running;

    if (isRunning) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Загрузить сохранение?'),
          content: const Text(
            'Текущая симуляция будет прервана. Несохранённые изменения будут утеряны.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Загрузить'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    bloc.add(GameLoaded(slot));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сохранение успешно загружено.'),
          duration: Duration(seconds: 2),
        ),
      );
      context.go(AppRoutePaths.simulator);
    }
  }

  Future<void> _onDeleteSave(String slot) async {
    final save = _saves[slot];
    final isAutosave = slot == SaveStorage.autosaveSlot;
    final title =
        save?.title ?? (isAutosave ? 'Пекарня «Успех»' : 'Сохранение');
    final confirm = await showDeleteSaveDialog(
      context,
      title: title,
      isAutosave: isAutosave,
    );

    if (confirm && mounted) {
      final bloc = context.read<SimulationBloc>();
      final prevRevision = bloc.state.revision;
      final doneFuture = bloc.stream.firstWhere(
        (s) => s.revision > prevRevision,
      );
      bloc.add(SaveDeleted(slot));
      await doneFuture;
      await _loadSaves();
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Сохранение удалено.'),
              duration: Duration(seconds: 2),
            ),
          );
      }
    }
  }

  Future<void> _onResetAllProgress() async {
    final reset = await confirmAndResetAllProgress(context);
    if (reset && mounted) {
      setState(() => _autosaveOverride = null);
      await _loadSaves();
    }
  }

  Future<void> _onCreateManualSave() async {
    final bloc = context.read<SimulationBloc>();
    if (bloc.simulation == null) return;

    final controller = TextEditingController(text: 'Ручное сохранение');
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сохранить игру'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Название сохранения',
            hintText: 'Например: До повышения цен',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );

    if (title != null && title.isNotEmpty && mounted) {
      final slot = 'manual_${DateTime.now().millisecondsSinceEpoch}';
      bloc.add(ManualSaveRequested(slot: slot, title: title));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await _loadSaves();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Игра успешно сохранена!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SimulationBloc, SimulationState>(
      listenWhen: (prev, curr) =>
          prev.activeSlot != curr.activeSlot ||
          prev.status != curr.status ||
          (prev.view == null) != (curr.view == null) ||
          prev.view?.date.month != curr.view?.date.month,
      listener: (_, _) => _loadSaves(),
      child: BlocBuilder<SimulationBloc, SimulationState>(
        builder: (context, simState) {
          final isDesktop = isDesktopLayout(context);
          final bloc = context.read<SimulationBloc>();
          final isAutosaveEnabled =
              _autosaveOverride ?? simState.isAutosaveEnabled;
          final hasActiveSimulation = bloc.simulation != null;

          // Сортировка слотов: автосохранение всегда первым
          final sortedSlots = _saves.keys.toList()
            ..sort((a, b) {
              if (a == SaveStorage.autosaveSlot) return -1;
              if (b == SaveStorage.autosaveSlot) return 1;
              final saveA = _saves[a]!;
              final saveB = _saves[b]!;
              return saveB.createdAt.compareTo(saveA.createdAt);
            });

          final bodyColumn = Column(
            children: [
              Expanded(
                child: ListView(
                  padding: AppSpacing.screenPadding,
                  children: [
                    PageHeader(
                      title: 'Сохранения',
                      onBackPressed: isDesktop
                          ? null
                          : () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(AppRoutePaths.more);
                              }
                            },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Переключатель автосохранения (по макету N12)
                    _buildAutosaveToggleCard(isAutosaveEnabled, (val) {
                      setState(() => _autosaveOverride = val);
                      bloc.add(AutosaveToggled(val));
                    }),
                    const SizedBox(height: AppSpacing.md),

                    // Кнопка сохранения текущей игры, если игра активна
                    if (hasActiveSimulation) ...[
                      OutlinedButton.icon(
                        onPressed: _onCreateManualSave,
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        label: const Text('Сохранить текущую игру'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    if (_isLoading)
                      const SizedBox.shrink()
                    else if (_saves.isEmpty)
                      _buildEmptySavesState()
                    else
                      ...sortedSlots.map((slot) {
                        final save = _saves[slot]!;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: _buildSaveCard(slot, save),
                        );
                      }),
                    const SizedBox(height: AppSpacing.sm),
                    _buildResetProgressCard(),
                  ],
                ),
              ),

              // Кнопка «+ Новая игра» внизу экрана (макет N12)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      if (isDesktop) {
                        context.go(AppRoutePaths.cases);
                      } else {
                        context.push(AppRoutePaths.chooseBusiness);
                      }
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      isDesktop ? '+ Запустить новый кейс' : '+ Новая игра',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppSpacing.borderRadiusMd,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );

          return Scaffold(
            body: SafeArea(
              child: isDesktop
                  ? Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 880),
                        child: bodyColumn,
                      ),
                    )
                  : bodyColumn,
            ),
          );
        },
      ),
    );
  }

  Widget _buildAutosaveToggleCard(
    bool isEnabled,
    ValueChanged<bool> onChanged,
  ) {
    return Card(
      elevation: 0,
      color: AppColors.primaryLight.withValues(alpha: 0.3),
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: SwitchListTile(
        key: const Key('autosave_switch_tile'),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        secondary: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: const Icon(
            Icons.save_outlined,
            color: AppColors.primaryDark,
            size: 22,
          ),
        ),
        title: const Text('Автосохранение', style: AppTextStyles.titleMedium),
        subtitle: Text(
          isEnabled ? 'Включено' : 'Выключено',
          style: AppTextStyles.bodySmall.copyWith(
            color: isEnabled ? AppColors.primaryDark : AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        value: isEnabled,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildSaveCard(String slot, SimulationSave save) {
    final isAutosave = slot == SaveStorage.autosaveSlot;

    // Виртуальная дата
    String virtDateText = save.virtualDate;
    final parsedSimDate = SimDate.tryParse(save.virtualDate);
    if (parsedSimDate != null) {
      virtDateText = formatSimDate(parsedSimDate);
    }

    // Реальная дата
    String realDateText = save.createdAt;
    final realDt = DateTime.tryParse(save.createdAt);
    if (realDt != null) {
      realDateText = formatDateTime(realDt);
    }

    return Card(
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Верхняя строка с иконкой, заголовком и бейджем
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: AppSpacing.borderRadiusSm,
                  ),
                  child: Icon(
                    isAutosave
                        ? Icons.save_outlined
                        : Icons.bookmark_outline_rounded,
                    color: AppColors.primaryDark,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAutosave ? 'Автосохранение' : 'Ручное сохранение',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        save.title ??
                            (isAutosave ? 'Пекарня «Успех»' : 'Сохранение'),
                        style: AppTextStyles.titleMedium,
                      ),
                    ],
                  ),
                ),
                if (isAutosave) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Text(
                      'Последнее',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                IconButton(
                  key: Key('delete_save_$slot'),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                  ),
                  onPressed: () => _onDeleteSave(slot),
                  tooltip: isAutosave
                      ? 'Удалить автосохранение'
                      : 'Удалить сохранение',
                ),
              ],
            ),
            const Divider(height: AppSpacing.lg, color: AppColors.cardBorder),

            // Данные о датах (по макету N12)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Виртуальная дата', style: AppTextStyles.bodyMedium),
                Text(virtDateText, style: AppTextStyles.labelMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Реальная дата', style: AppTextStyles.bodyMedium),
                Text(realDateText, style: AppTextStyles.labelMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Кнопка загрузить
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => _onLoadSave(slot),
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const Text('Загрузить'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.cardBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: 10,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResetProgressCard() {
    return Card(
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
            final compact = constraints.maxWidth < 520;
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
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.dangerDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Удалить все сохранения, активную игру и прогресс книги',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final resetButton = OutlinedButton.icon(
              key: const Key('saves_reset_progress_btn'),
              onPressed: _onResetAllProgress,
              icon: const Icon(Icons.delete_forever_outlined, size: 18),
              label: const Text('Сбросить'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              ),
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

  Widget _buildEmptySavesState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.bookmark_border_rounded,
              size: 48,
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text('Нет сохранённых игр', style: AppTextStyles.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Начните новую симуляцию или включите автосохранение',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

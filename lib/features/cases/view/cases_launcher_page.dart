import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/storage/save_storage.dart';
import '../../../core/widgets/reset_progress_dialog.dart';
import '../../../engine/cases/case_definition.dart';
import '../../../engine/cases/cases_catalog.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/enterprises_catalog.dart';
import '../../../engine/settings/realism_settings.dart';
import '../../../engine/settings/sim_settings.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран выбора режима запуска и учебных кейсов (`/cases`, D12)
/// по макету `mockups_desktop/desktop_06_cases_launcher.jpg`.
class CasesLauncherPage extends StatefulWidget {
  final bool embedded;

  const CasesLauncherPage({super.key, this.embedded = false});

  @override
  State<CasesLauncherPage> createState() => _CasesLauncherPageState();
}

class _CasesLauncherPageState extends State<CasesLauncherPage> {
  int _selectedMode = 0; // 0: Кейсы, 1: Свободная лаборатория, 2: Сохранения
  String _selectedCaseId = CasesCatalog.case02Shock.id;
  String _selectedBusinessId = 'bakery';
  String _selectedTaxSystem = 'general';
  late SimDifficulty _selectedDifficulty;
  bool _autoHolidayPlan = false;
  final int _seed = 42;
  Map<String, SimulationSave> _saves = const {};
  bool _isLoadingSaves = false;

  @override
  void initState() {
    super.initState();
    _selectedDifficulty = CasesCatalog.case02Shock.defaultDifficulty;
    _loadSaves();
  }

  Future<void> _loadSaves() async {
    if (_isLoadingSaves) return;
    _isLoadingSaves = true;
    try {
      final storage = context.read<SimulationBloc>().saveStorage;
      final saves = await storage.getAllSaves();
      if (mounted) {
        setState(() => _saves = saves);
      }
    } catch (_) {
    } finally {
      _isLoadingSaves = false;
    }
  }

  Future<void> _onDeleteSave(String slot, SimulationSave save) async {
    final isAutosave = slot == SaveStorage.autosaveSlot;
    final title =
        save.title ?? (isAutosave ? 'Пекарня «Успех»' : 'Сохранённая сессия');
    final confirmed = await showDeleteSaveDialog(
      context,
      title: title,
      isAutosave: isAutosave,
    );
    if (!confirmed || !mounted) return;

    final bloc = context.read<SimulationBloc>();
    final prevRevision = bloc.state.revision;
    final doneFuture = bloc.stream.firstWhere((s) => s.revision > prevRevision);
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

  CaseDefinition get _selectedCase =>
      CasesCatalog.findById(_selectedCaseId) ?? CasesCatalog.case02Shock;

  SimSettings _buildConfiguredSettings(SimDifficulty difficulty) {
    final base = switch (difficulty) {
      SimDifficulty.textbook => SimSettings.defaults(),
      SimDifficulty.realistic => SimSettings.realistic(),
      SimDifficulty.hard => SimSettings.hard(),
    };
    return base.copyWith(
      realism: base.realism.copyWith(autoHolidayPlan: _autoHolidayPlan),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = isDesktopLayout(context);
    final autosave = _saves['autosave'];

    final content = SingleChildScrollView(
      key: const Key('cases_launcher_page'),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Заголовок экрана
              const Text(
                'Запуск симуляции и учебные кейсы',
                style: AppTextStyles.displayMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Выберите практическое задание с проверяемыми KPI, свободную лабораторию или сохранённую сессию.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Быстрый возврат к автосохранению (если есть)
              if (autosave != null) ...[
                _buildAutosaveBanner(context, autosave),
                const SizedBox(height: AppSpacing.md),
              ],

              // Переключатель 3 режимов
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  ChoiceChip(
                    key: const Key('cases_mode_cases'),
                    label: const Text('Учебные кейсы'),
                    selected: _selectedMode == 0,
                    onSelected: (_) => setState(() => _selectedMode = 0),
                  ),
                  ChoiceChip(
                    key: const Key('cases_mode_sandbox'),
                    label: const Text('Свободная лаборатория'),
                    selected: _selectedMode == 1,
                    onSelected: (_) => setState(() => _selectedMode = 1),
                  ),
                  ChoiceChip(
                    key: const Key('cases_mode_saves'),
                    label: Text('Загрузить сохранение (${_saves.length})'),
                    selected: _selectedMode == 2,
                    onSelected: (_) => setState(() => _selectedMode = 2),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Содержимое выбранного режима
              switch (_selectedMode) {
                0 => _buildCasesMode(context, isDesktop),
                1 => _buildSandboxMode(context),
                2 => _buildSavesMode(context),
                _ => _buildCasesMode(context, isDesktop),
              },
            ],
          ),
        ),
      ),
    );

    final wrapped = BlocListener<SimulationBloc, SimulationState>(
      listenWhen: (prev, curr) =>
          prev.activeSlot != curr.activeSlot ||
          prev.status != curr.status ||
          (prev.view == null) != (curr.view == null) ||
          prev.view?.date.month != curr.view?.date.month,
      listener: (_, _) => _loadSaves(),
      child: content,
    );

    if (widget.embedded) return wrapped;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: wrapped),
    );
  }

  Widget _buildAutosaveBanner(BuildContext context, SimulationSave autosave) {
    final caseTitle = autosave.activeCaseId != null
        ? (CasesCatalog.findById(autosave.activeCaseId)?.shortTitle ?? 'Кейс')
        : 'Свободная лаборатория';

    return Container(
      key: const Key('cases_autosave_banner'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.primaryLight),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.history_rounded,
            color: AppColors.primaryDark,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Продолжить последнюю сессию: ${autosave.title} · $caseTitle · ${autosave.virtualDate}',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilledButton.icon(
            key: const Key('cases_continue_autosave_btn'),
            onPressed: () {
              context.read<SimulationBloc>().add(const GameLoaded('autosave'));
              GoRouter.maybeOf(context)?.go(AppRoutePaths.simulator);
            },
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: const Text('Продолжить'),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            key: const Key('cases_delete_autosave_banner_btn'),
            onPressed: () => _onDeleteSave(SaveStorage.autosaveSlot, autosave),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.danger,
            ),
            tooltip: 'Удалить автосохранение',
          ),
        ],
      ),
    );
  }

  Widget _buildCasesMode(BuildContext context, bool isDesktop) {
    final cases = CasesCatalog.all;
    final selected = _selectedCase;

    final cardsGrid = isDesktop
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _CaseGridCard(
                        caseDef: cases[0],
                        isSelected: _selectedCaseId == cases[0].id,
                        onTap: () => _onSelectCase(cases[0]),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _CaseGridCard(
                        caseDef: cases[1],
                        isSelected: _selectedCaseId == cases[1].id,
                        onTap: () => _onSelectCase(cases[1]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _CaseGridCard(
                        caseDef: cases[2],
                        isSelected: _selectedCaseId == cases[2].id,
                        onTap: () => _onSelectCase(cases[2]),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _CaseGridCard(
                        caseDef: cases[3],
                        isSelected: _selectedCaseId == cases[3].id,
                        onTap: () => _onSelectCase(cases[3]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )
        : Column(
            children: [
              for (final c in cases) ...[
                _CaseGridCard(
                  caseDef: c,
                  isSelected: _selectedCaseId == c.id,
                  stretchFooter: false,
                  onTap: () => _onSelectCase(c),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          );

    final configPanel = _buildCaseConfigPanel(context, selected);

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 60, child: cardsGrid),
          const SizedBox(width: AppSpacing.lg),
          Expanded(flex: 40, child: configPanel),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardsGrid,
        const SizedBox(height: AppSpacing.lg),
        configPanel,
      ],
    );
  }

  void _onSelectCase(CaseDefinition c) {
    setState(() {
      _selectedCaseId = c.id;
      _selectedDifficulty = c.defaultDifficulty;
    });
  }

  Widget _buildCaseConfigPanel(BuildContext context, CaseDefinition selected) {
    final startCashStr = switch (selected.id) {
      'case_01_start' => '12 000 Br',
      'case_02_shock' => '8 500 Br',
      'case_03_capex' => '10 000 Br',
      'case_04_crisis' => '2 800 Br',
      _ => '18 744 Br',
    };
    final inflationStr = selected.id == 'case_02_shock'
        ? '9% в год'
        : '6% в год';
    final equipStr = selected.id == 'case_03_capex'
        ? 'Печь изношена (55%)'
        : (_selectedDifficulty == SimDifficulty.textbook
              ? 'Базовый износ'
              : 'Реалистичный (старение ОС)');
    final eventsStr = switch (selected.id) {
      'case_02_shock' => 'Повышенная + гарантир. E01/E03',
      'case_04_crisis' => 'Кризисный старт (долг 3 400 Br, спрос −18%)',
      _ =>
        _selectedDifficulty == SimDifficulty.textbook
            ? 'Учебная частота (12 событий)'
            : 'Реалистичная (17 событий)',
    };

    return Material(
      key: const Key('case_config_panel'),
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ООО «Пекарня „Успех“»',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Параметры запуска · ${selected.shortTitle} (${selected.durationMonths} мес.)',
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),

            const Text(
              'Уровень реалистичности экономики',
              style: AppTextStyles.labelMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _buildDifficultyChip(SimDifficulty.textbook),
                _buildDifficultyChip(SimDifficulty.realistic),
                _buildDifficultyChip(SimDifficulty.hard),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            const Text(
              'Стартовые условия кейса',
              style: AppTextStyles.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            _ConditionRow(label: 'Деньги на счёте', value: startCashStr),
            _ConditionRow(label: 'Инфляция закупок', value: inflationStr),
            _ConditionRow(label: 'Износ оборудования', value: equipStr),
            _ConditionRow(label: 'Частота событий', value: eventsStr),
            const _ConditionRow(
              label: 'Юрисдикция и налоги',
              value: 'РБ 2026 · НДС 10/20% · ФСЗН 34,6%',
            ),

            if (_selectedDifficulty != SimDifficulty.textbook) ...[
              const SizedBox(height: AppSpacing.xs),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  'Авто-план на праздники (E11)',
                  style: AppTextStyles.bodySmall,
                ),
                value: _autoHolidayPlan,
                onChanged: (v) => setState(() => _autoHolidayPlan = v),
              ),
            ],

            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () =>
                  GoRouter.maybeOf(context)?.go(AppRoutePaths.settings),
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('Настроить параметры вручную'),
            ),
            const SizedBox(height: AppSpacing.sm),

            FilledButton.icon(
              key: Key('start_case_${selected.id}'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () {
                final settings = _buildConfiguredSettings(_selectedDifficulty);
                context.read<SimulationBloc>().add(
                  CaseStarted(
                    caseDefinition: selected,
                    difficulty: _selectedDifficulty,
                    seed: _seed,
                    baseSettings: settings,
                  ),
                );
                GoRouter.maybeOf(context)?.go(AppRoutePaths.simulator);
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text('Запустить ${selected.shortTitle}'),
            ),
          ],
        ),
      ),
    );
  }

  String _difficultyTitle(SimDifficulty diff) => switch (diff) {
    SimDifficulty.textbook => 'По методичке',
    SimDifficulty.realistic => 'Реалистичный',
    SimDifficulty.hard => 'Жёсткий',
  };

  String _difficultyDescription(SimDifficulty diff) => switch (diff) {
    SimDifficulty.textbook => 'Учебный эталон (18 744 Br, точные прогнозы)',
    SimDifficulty.realistic => 'Живое предприятие: 7 механик, вилка ±15%',
    SimDifficulty.hard => 'Усиленное давление рынка и старт с 6 000 Br',
  };

  Widget _buildDifficultyChip(SimDifficulty diff) {
    return ChoiceChip(
      key: Key('difficulty_chip_${diff.name}'),
      label: Text(_difficultyTitle(diff)),
      selected: _selectedDifficulty == diff,
      onSelected: (_) => setState(() => _selectedDifficulty = diff),
    );
  }

  Widget _buildSandboxMode(BuildContext context) {
    final basePreset = EnterprisesCatalog.presetById(_selectedBusinessId);
    final selectedEntry = EnterprisesCatalog.entryById(_selectedBusinessId);
    final previewCash = _selectedBusinessId == 'bakery'
        ? switch (_selectedDifficulty) {
            SimDifficulty.textbook => const Money(1874420),
            SimDifficulty.realistic => const Money(850000),
            SimDifficulty.hard => const Money(600000),
          }
        : switch (_selectedDifficulty) {
            SimDifficulty.textbook => basePreset.initialCash,
            SimDifficulty.realistic => basePreset.initialCash.multiplyRate(
              0.70,
            ),
            SimDifficulty.hard => basePreset.initialCash.multiplyRate(0.50),
          };
    final configuredPreset = basePreset.withInitialCash(previewCash);

    return Material(
      key: const Key('cases_sandbox_panel'),
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Свободная экономическая лаборатория',
              style: AppTextStyles.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Экспериментируйте без ограничения срока: тестируйте ценовую эластичность, инвестпроекты и живую динамику предприятия.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            const Text('Предприятие:', style: AppTextStyles.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final entry in EnterprisesCatalog.entries)
                  ChoiceChip(
                    key: Key('sandbox_business_${entry.businessId}'),
                    avatar: Icon(switch (entry.businessId) {
                      'furniture' => Icons.chair_rounded,
                      'textile' => Icons.checkroom_rounded,
                      _ => Icons.bakery_dining_rounded,
                    }, size: 16),
                    label: Text(entry.shortTitle),
                    selected: _selectedBusinessId == entry.businessId,
                    onSelected: (_) =>
                        setState(() => _selectedBusinessId = entry.businessId),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            const Text(
              'Профиль реалистичности:',
              style: AppTextStyles.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                _buildDifficultyChip(SimDifficulty.textbook),
                _buildDifficultyChip(SimDifficulty.realistic),
                _buildDifficultyChip(SimDifficulty.hard),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            const Text(
              'Налоговый режим (РБ):',
              style: AppTextStyles.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                ChoiceChip(
                  key: const Key('sandbox_tax_general'),
                  label: Text(
                    'ОСН (НДС ${basePreset.productVatRateBp ~/ 100}%)',
                  ),
                  selected: _selectedTaxSystem == 'general',
                  onSelected: (_) =>
                      setState(() => _selectedTaxSystem = 'general'),
                ),
                ChoiceChip(
                  key: const Key('sandbox_tax_usn'),
                  label: const Text('УСН 6% (без НДС)'),
                  selected: _selectedTaxSystem == 'usn',
                  onSelected: (_) => setState(() => _selectedTaxSystem = 'usn'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _ConditionRow(
              label: 'Предприятие',
              value: selectedEntry.economicHighlight,
            ),
            _ConditionRow(
              label: 'Стартовый остаток денег',
              value: formatMoney(previewCash, showKopecks: false),
            ),
            _ConditionRow(
              label: 'Режим экономики',
              value: _difficultyDescription(_selectedDifficulty),
            ),
            const _ConditionRow(
              label: 'Зерно генератора (seed)',
              value: '42 (детерминированный прогон)',
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  key: const Key('sandbox_choose_business_btn'),
                  onPressed: () => GoRouter.maybeOf(
                    context,
                  )?.go(AppRoutePaths.chooseBusiness),
                  icon: const Icon(Icons.storefront_outlined, size: 18),
                  label: const Text('Настроить вручную'),
                ),
                FilledButton.icon(
                  key: const Key('launch_sandbox_btn'),
                  onPressed: () {
                    final baseSettings = _buildConfiguredSettings(
                      _selectedDifficulty,
                    );
                    final configuredSettings = baseSettings.copyWith(
                      tax: baseSettings.tax.copyWith(
                        taxSystem: _selectedTaxSystem,
                      ),
                    );
                    context.read<SimulationBloc>().add(
                      GameStarted(
                        preset: configuredPreset,
                        settings: configuredSettings,
                        seed: _seed,
                      ),
                    );
                    GoRouter.maybeOf(context)?.go(AppRoutePaths.simulator);
                  },
                  icon: const Icon(Icons.science_outlined),
                  label: const Text('Запустить свободную лабораторию'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavesMode(BuildContext context) {
    if (_saves.isEmpty) {
      return Container(
        key: const Key('cases_saves_panel'),
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppSpacing.borderRadiusLg,
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Column(
          children: [
            Icon(Icons.save_outlined, size: 40, color: AppColors.textMuted),
            SizedBox(height: AppSpacing.sm),
            Text(
              'Сохранённых сессий пока нет',
              style: AppTextStyles.titleMedium,
            ),
            SizedBox(height: AppSpacing.xs),
            Text(
              'Запустите любой учебный кейс или свободную лабораторию — прогресс будет автоматически сохраняться.',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final entries = _saves.entries.toList();
    return Material(
      key: const Key('cases_saves_panel'),
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in entries) ...[
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                leading: const Icon(
                  Icons.folder_open_rounded,
                  color: AppColors.primaryDark,
                ),
                title: Text(
                  entry.value.title ?? 'Сохранённая сессия',
                  style: AppTextStyles.titleSmall,
                ),
                subtitle: Text(
                  'Слот: ${entry.key} · Дата: ${entry.value.virtualDate}',
                  style: AppTextStyles.bodySmall,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: Key('cases_delete_save_${entry.key}'),
                      onPressed: () => _onDeleteSave(entry.key, entry.value),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                      tooltip: 'Удалить сохранение',
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    FilledButton(
                      onPressed: () {
                        context.read<SimulationBloc>().add(
                          GameLoaded(entry.key),
                        );
                        GoRouter.maybeOf(context)?.go(AppRoutePaths.simulator);
                      },
                      child: const Text('Загрузить'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}

class _CaseGridCard extends StatelessWidget {
  final CaseDefinition caseDef;
  final bool isSelected;
  final bool stretchFooter;
  final VoidCallback onTap;

  const _CaseGridCard({
    required this.caseDef,
    required this.isSelected,
    this.stretchFooter = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg = switch (caseDef.id) {
      'case_01_start' => AppColors.primaryLight,
      'case_02_shock' => AppColors.warningLight,
      'case_03_capex' => AppColors.infoLight,
      'case_04_crisis' => AppColors.dangerLight,
      _ => AppColors.surfaceMuted,
    };
    final badgeFg = switch (caseDef.id) {
      'case_01_start' => AppColors.primaryDark,
      'case_02_shock' => AppColors.warningDark,
      'case_03_capex' => AppColors.infoDark,
      'case_04_crisis' => AppColors.dangerDark,
      _ => AppColors.textPrimary,
    };

    return Material(
      key: Key('case_card_${caseDef.id}'),
      color: isSelected ? AppColors.primarySurface : AppColors.surface,
      borderRadius: AppSpacing.borderRadiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.borderRadiusLg,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.cardBorder,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: stretchFooter ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: AppSpacing.borderRadiusPill,
                      ),
                      child: Text(
                        caseDef.difficultyBadge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: badgeFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                caseDef.title,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                caseDef.description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              if (stretchFooter) const Spacer(),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final goal in caseDef.goals)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppSpacing.borderRadiusPill,
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        goal.title,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConditionRow extends StatelessWidget {
  final String label;
  final String value;

  const _ConditionRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 45,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 55,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

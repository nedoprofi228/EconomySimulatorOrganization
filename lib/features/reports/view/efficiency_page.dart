import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/formulas/result.dart';
import '../../../engine/money.dart';
import '../../../engine/reports/efficiency_report.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../widgets/dupont_card.dart';
import '../widgets/period_selector_card.dart';
import '../widgets/product_efficiency_card.dart';

/// Экран «Экономическая эффективность» (E03).
class EfficiencyPage extends StatefulWidget {
  final bool embedded;

  const EfficiencyPage({super.key, this.embedded = false});

  @override
  State<EfficiencyPage> createState() => _EfficiencyPageState();
}

enum _NormGrade { good, warning, risk }

class _EfficiencyPageState extends State<EfficiencyPage> {
  static const List<String> _categories = [
    'Рентабельность',
    'Отдача ресурсов',
    'Оборотные',
    'Труд',
    'Устойчивость РБ',
    'Продукты',
  ];

  int _selectedCategory = 0;
  int _selectedMonthOffset = 0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final sim = context.read<SimulationBloc>().simulation;
        final enterprise = sim?.enterprise;

        if (enterprise == null) {
          const empty = EmptyState(
            icon: Icons.analytics_outlined,
            title: 'Симуляция не запущена',
            description:
                'Запустите предприятие, чтобы рассчитать показатели эффективности.',
          );
          if (widget.embedded) return empty;
          return Scaffold(
            appBar: AppBar(title: const Text('Экономическая эффективность')),
            body: empty,
          );
        }

        final monthlyReports = enterprise.monthlyReports;
        final totalPeriods = monthlyReports.length + 1;
        final currentPeriodIndex = (totalPeriods - 1 + _selectedMonthOffset)
            .clamp(0, totalPeriods - 1);
        final int? monthlyReportIndex =
            currentPeriodIndex < monthlyReports.length
            ? currentPeriodIndex
            : null;

        final report = buildEfficiencyReport(
          enterprise: enterprise,
          monthlyReportIndex: monthlyReportIndex,
        );

        final periodLabel = report.isClosedMonth
            ? '${formatSimMonthYear(report.to)} · Закрыт'
            : '${formatSimMonthYear(report.to)} (MTD · ${report.periodDays} дн.)';

        final desktop = isDesktopLayout(context);
        final categoryWidgets = switch (_selectedCategory) {
          0 => _buildProfitabilityTab(context, report),
          1 => _buildResourcesTab(context, report),
          2 => _buildWorkingCapitalTab(context, report),
          3 => _buildLaborTab(context, report),
          4 => _buildSolvencyTab(context, report),
          5 => _buildProductsTab(context, report),
          _ => _buildProfitabilityTab(context, report),
        };

        final bodyContent = SafeArea(
          child: desktop
              ? _buildDesktopBody(
                  context: context,
                  report: report,
                  periodLabel: periodLabel,
                  currentPeriodIndex: currentPeriodIndex,
                  totalPeriods: totalPeriods,
                  categoryWidgets: categoryWidgets,
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: ChipTabs(
                        items: _categories,
                        selectedIndex: _selectedCategory,
                        onSelected: (index) {
                          setState(() {
                            _selectedCategory = index;
                          });
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.xs,
                      ),
                      child: PeriodSelectorCard(
                        periodLabel: periodLabel,
                        onPrevious: currentPeriodIndex > 0
                            ? () {
                                setState(() {
                                  _selectedMonthOffset--;
                                });
                              }
                            : null,
                        onNext: currentPeriodIndex < totalPeriods - 1
                            ? () {
                                setState(() {
                                  _selectedMonthOffset++;
                                });
                              }
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Expanded(
                      child: ListView(
                        key: ValueKey(_selectedCategory),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.xs,
                        ),
                        children: [
                          ...categoryWidgets,
                          const SizedBox(height: AppSpacing.xxl),
                        ],
                      ),
                    ),
                  ],
                ),
        );

        if (widget.embedded) {
          return bodyContent;
        }

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Назад',
              onPressed: () => _handleBack(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Экономическая эффективность',
                  style: AppTextStyles.titleMedium,
                ),
                Text(
                  'Пекарня «Успех»',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          body: bodyContent,
        );
      },
    );
  }

  Widget _buildDesktopBody({
    required BuildContext context,
    required EfficiencyReport report,
    required String periodLabel,
    required int currentPeriodIndex,
    required int totalPeriods,
    required List<Widget> categoryWidgets,
  }) {
    final cards = categoryWidgets.where((w) => w is! SizedBox).toList();
    final leftCards = <Widget>[];
    final rightCards = <Widget>[];
    for (var i = 0; i < cards.length; i++) {
      if (i.isEven) {
        leftCards.add(cards[i]);
      } else {
        rightCards.add(cards[i]);
      }
    }

    return Padding(
      key: const Key('desktop_efficiency_layout'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ChipTabs(
                  items: _categories,
                  selectedIndex: _selectedCategory,
                  onSelected: (index) {
                    setState(() {
                      _selectedCategory = index;
                    });
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              SizedBox(
                width: 320,
                child: PeriodSelectorCard(
                  periodLabel: periodLabel,
                  onPrevious: currentPeriodIndex > 0
                      ? () {
                          setState(() {
                            _selectedMonthOffset--;
                          });
                        }
                      : null,
                  onNext: currentPeriodIndex < totalPeriods - 1
                      ? () {
                          setState(() {
                            _selectedMonthOffset++;
                          });
                        }
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: Row(
              key: ValueKey(_selectedCategory),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 48,
                  child: ListView.separated(
                    itemCount: leftCards.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (_, i) => leftCards[i],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  flex: 52,
                  child: rightCards.isEmpty
                      ? const SizedBox.shrink()
                      : ListView.separated(
                          itemCount: rightCards.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (_, i) => rightCards[i],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildProfitabilityTab(
    BuildContext context,
    EfficiencyReport report,
  ) {
    final p = report.profitability;
    final delta = report.deltaVsPrevious;

    return [
      DupontCard(
        dupont: p.dupont,
        onHelpTap: () => _openLesson(context, '8.4'),
      ),
      const SizedBox(height: AppSpacing.md),
      SectionCard(
        title: 'Показатели рентабельности',
        subtitle: report.isClosedMonth
            ? 'Закрытый месяц (${report.periodDays} дн.)'
            : 'С начала месяца · годовой эквивалент приведён (×${_comma(report.annualizationFactor, 1)})',
        trailing: _helpButton(context, '8.4'),
        child: Column(
          children: [
            _metricRow(
              label: 'ROS (операционная)',
              result: p.rosOperating,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Преал / Выручка без НДС (F163)',
              deltaValue: delta?.rosOperatingDeltaPp,
              deltaUnit: ' п.п.',
              deltaDecimals: 1,
            ),
            _metricRow(
              label: 'Чистая ROS',
              result: p.rosNet,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Пч / Выручка без НДС',
            ),
            _metricRow(
              label: 'Валовая маржа (GPM)',
              result: p.grossMargin,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Пвал / Выручка без НДС',
            ),
            _metricRow(
              label: 'Рентабельность продукции (Rпрод)',
              result: p.productProfitability,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Преал / Полная себестоимость',
              deltaValue: delta?.productProfitabilityDeltaPp,
              deltaUnit: ' п.п.',
              deltaDecimals: 1,
            ),
            const Divider(height: AppSpacing.md),
            _metricRow(
              label: 'ROA за период',
              result: p.roaPeriod,
              formatter: (v) => '${_comma(v, 2)}%',
              subtitle: 'Пч / Средние активы за период',
            ),
            _metricRow(
              label: 'ROA (год. экв.)',
              result: p.roaAnnualized,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Годовой эквивалент по средним активам',
              deltaValue: delta?.roaAnnualDeltaPp,
              deltaUnit: ' п.п.',
              deltaDecimals: 1,
            ),
            _metricRow(
              label: 'ROE за период',
              result: p.roePeriod,
              formatter: (v) => '${_comma(v, 2)}%',
              subtitle: 'Пч / Средний собственный капитал',
            ),
            _metricRow(
              label: 'ROE (год. экв.)',
              result: p.roeAnnualized,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Годовой эквивалент по среднему СК',
              deltaValue: delta?.roeAnnualDeltaPp,
              deltaUnit: ' п.п.',
              deltaDecimals: 1,
            ),
            const Divider(height: AppSpacing.md),
            _metricRow(
              label: 'Рентабельность ОС (Rоф · год. экв.)',
              result: p.returnOnFixedAssetsAnnual,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Преал (год.) / Средние ОС',
            ),
            _metricRow(
              label: 'Рентабельность ОбС (Rобс · год. экв.)',
              result: p.returnOnWorkingCapitalAnnual,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Преал (год.) / Средние ОбС',
            ),
            _metricRow(
              label: 'Рентабельность произв. фондов (Rпф · год. экв.)',
              result: p.returnOnProductiveFundsAnnual,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'Преал (год.) / (Фср + ОбСср)',
            ),
            _metricRow(
              label: 'ROIC (год. экв.)',
              result: p.roicAnnual,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: 'EBIT × (1 − t) / Инвестированный капитал',
            ),
            const Divider(height: AppSpacing.md),
            _metricRow(
              label: 'Рентабельность материальных затрат',
              result: p.returnOnMaterialCosts,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
            _metricRow(
              label: 'Рентабельность ФОТ (с взносами)',
              result: p.returnOnPayroll,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
            _metricRow(
              label: 'Рентабельность амортизации',
              result: p.returnOnDepreciation,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildResourcesTab(
    BuildContext context,
    EfficiencyReport report,
  ) {
    final r = report.resources;
    final delta = report.deltaVsPrevious;

    return [
      SectionCard(
        title: 'Основные средства и амортизация',
        titleMaxLines: 2,
        trailing: _helpButton(context, 'L04'),
        child: Column(
          children: [
            _metricRow(
              label: 'Фондоотдача (Фо · год. экв.)',
              result: r.capitalProductivityAnnual,
              formatter: (v) => '${_comma(v, 2)} Br/Br',
              subtitle: 'В (год.) / Средние ОС по первоначальной стоимости',
              deltaValue: delta?.capitalProductivityDelta,
              deltaUnit: '',
              deltaDecimals: 2,
            ),
            _metricRow(
              label: 'Фондоёмкость (Фе · год. экв.)',
              result: r.capitalIntensity,
              formatter: (v) => _comma(v, 2),
              subtitle: 'Обратный показатель фондоотдачи',
            ),
            _metricRow(
              label: 'Отдача активных ОС (Фо.акт · год. экв.)',
              result: r.activeCapitalProductivityAnnual,
              formatter: (v) => '${_comma(v, 2)} Br/Br',
            ),
            _metricRow(
              label: 'Доля активных ОС',
              result: r.activeFixedAssetsSharePct,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
            _moneyMetricRow(
              label: 'Фондовооружённость труда (Фв)',
              result: r.capitalLaborRatio,
              subtitle: 'Средние ОС / Штат',
            ),
            const Divider(height: AppSpacing.md),
            _metricRow(
              label: 'Амортизациоотдача (Аотд)',
              result: r.amortizationProductivity,
              formatter: (v) => '${_comma(v, 2)} Br/Br',
            ),
            _metricRow(
              label: 'Амортизациоёмкость (Аёмк)',
              result: r.amortizationIntensity,
              formatter: (v) => _comma(v, 3),
            ),
            _metricRow(
              label: 'Коэффициент износа (Киз)',
              result: r.wearRatioPct,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
            _metricRow(
              label: 'Коэффициент годности (Кгодн)',
              result: r.fitnessRatioPct,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      SectionCard(
        title: 'Материалы, затраты и загрузка мощностей',
        titleMaxLines: 2,
        trailing: _helpButton(context, '5.3'),
        child: Column(
          children: [
            _metricRow(
              label: 'Материалоотдача (Мо)',
              result: r.materialProductivity,
              formatter: (v) => '${_comma(v, 2)} Br/Br',
              subtitle: 'Выручка / Материальные затраты',
            ),
            _metricRow(
              label: 'Материалоёмкость (Ме)',
              result: r.materialIntensity,
              formatter: (v) => _comma(v, 3),
            ),
            _metricRow(
              label: 'Доля порчи в выпуске',
              result: r.spoilageShareOfOutputPct,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
            _metricRow(
              label: 'Затраты на 1 рубль выручки (З₁р)',
              result: r.costPerRuble,
              formatter: (v) => '${_comma(v, 2)} Br',
            ),
            _metricRow(
              label: 'Затратоотдача (В / Сполн)',
              result: r.costProductivity,
              formatter: (v) => _comma(v, 2),
            ),
            _metricRow(
              label: 'Оборачиваемость активов (год. экв.)',
              result: r.assetTurnoverAnnual,
              formatter: (v) => _comma(v, 2),
            ),
            const Divider(height: AppSpacing.md),
            _metricRow(
              label: 'Загрузка печи',
              result: r.ovenUtilizationPct,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
            _metricRow(
              label: 'Загрузка труда пекарей',
              result: r.bakerUtilizationPct,
              formatter: (v) => '${_comma(v, 1)}%',
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildWorkingCapitalTab(
    BuildContext context,
    EfficiencyReport report,
  ) {
    final wc = report.workingCapital;
    final delta = report.deltaVsPrevious;

    return [
      SectionCard(
        title: 'Оборачиваемость оборотных средств',
        titleMaxLines: 2,
        trailing: _helpButton(context, 'L05'),
        child: Column(
          children: [
            _metricRow(
              label: 'Коэффициент оборачиваемости (Коб · год. экв.)',
              result: wc.turnoverRatioAnnual,
              formatter: (v) => '${_comma(v, 2)} об.',
              subtitle: 'Годовая выручка / Средние ОбС',
            ),
            _metricRow(
              label: 'Длительность 1 оборота (Тоб)',
              result: wc.turnoverDurationDays,
              formatter: (v) => '${_comma(v, 1)} дн.',
              deltaValue: delta?.turnoverDaysDelta,
              deltaUnit: ' дн.',
              deltaDecimals: 1,
              higherIsBetter: false,
            ),
            _metricRow(
              label: 'Коэффициент закрепления (Кз · год. экв.)',
              result: wc.capitalFixingRatio,
              formatter: (v) => _comma(v, 3),
              subtitle: 'Средние ОбС / Годовая выручка',
            ),
            ValueRow(
              label: 'Чистый оборотный капитал (СОС)',
              value: formatMoney(wc.netWorkingCapital),
              subtitle: 'Оборотные активы − Краткосрочные обязательства',
            ),
            _moneyMetricRow(
              label: 'Относительное высвобождение (Эотн)',
              result: wc.relativeCapitalRelease,
              subtitle: wc.relativeCapitalRelease.isDefined
                  ? (wc.relativeCapitalRelease.valueOrThrow >= Money.zero
                        ? 'Высвобождение капитала за счёт ускорения оборота'
                        : 'Дополнительное вовлечение капитала из-за замедления')
                  : null,
            ),
            const Divider(height: AppSpacing.md),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Операционный и финансовый цикл',
                    style: AppTextStyles.titleSmall,
                  ),
                ),
                _helpButton(context, '3.1'),
              ],
            ),
            _metricRow(
              label: 'Оборачиваемость запасов (DIO)',
              result: wc.dioDays,
              formatter: (v) => '${_comma(v, 1)} дн.',
            ),
            _metricRow(
              label: 'Оборачиваемость дебиторки (DSO)',
              result: wc.dsoDays,
              formatter: (v) => '${_comma(v, 1)} дн.',
            ),
            _metricRow(
              label: 'Оборачиваемость кредиторки (DPO)',
              result: wc.dpoDays,
              formatter: (v) => '${_comma(v, 1)} дн.',
            ),
            _metricRow(
              label: 'Операционный цикл (DIO + DSO)',
              result: wc.operatingCycleDays,
              formatter: (v) => '${_comma(v, 1)} дн.',
            ),
            _metricRow(
              label: 'Финансовый цикл (CCC)',
              result: wc.cashConversionCycleDays,
              formatter: (v) => '${_comma(v, 1)} дн.',
              subtitle: 'DIO + DSO − DPO (дни, требующие финансирования)',
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildLaborTab(BuildContext context, EfficiencyReport report) {
    final l = report.labor;
    final delta = report.deltaVsPrevious;

    final advanceBadge = l.advanceRatio.isDefined
        ? _normBadge(
            text: l.advanceRatio.valueOrThrow >= 1.0 ? '≥ 1,00' : '< 1,00',
            grade: l.advanceRatio.valueOrThrow >= 1.0
                ? _NormGrade.good
                : _NormGrade.warning,
          )
        : null;

    return [
      SectionCard(
        title: 'Производительность и оплата труда',
        titleMaxLines: 2,
        trailing: _helpButton(context, 'L06'),
        child: Column(
          children: [
            ValueRow(
              label: 'Численность персонала',
              value: '${l.headcount} чел.',
              subtitle: 'В том числе пекарей: ${l.bakersCount} чел.',
            ),
            _metricRow(
              label: 'Выработка на 1 сотрудника',
              result: l.outputPerEmployeeUnits,
              formatter: (v) => '${_comma(v, 0)} шт.',
            ),
            _metricRow(
              label: 'Выработка на 1 пекаря',
              result: l.outputPerBakerUnits,
              formatter: (v) => '${_comma(v, 0)} шт.',
            ),
            _moneyMetricRow(
              label: 'Выручка на 1 сотрудника (ПТ)',
              result: l.revenuePerEmployee,
            ),
            _moneyMetricRow(
              label: 'Выручка на 1 пекаря',
              result: l.revenuePerBaker,
            ),
            const Divider(height: AppSpacing.md),
            _metricRow(
              label: 'Зарплатоотдача (без взносов · В / ФОТ)',
              result: l.wageProductivityGross,
              formatter: (v) => '${_comma(v, 2)} Br/Br',
            ),
            _metricRow(
              label: 'Зарплатоотдача (с взносами · В / ФОТобщ)',
              result: l.wageProductivityTotal,
              formatter: (v) => '${_comma(v, 2)} Br/Br',
              deltaValue: delta?.wageProductivityDelta,
              deltaUnit: '',
              deltaDecimals: 2,
            ),
            _metricRow(
              label: 'Зарплатоёмкость (с взносами · ФОТобщ / В)',
              result: l.wageIntensityTotal,
              formatter: (v) => _comma(v, 3),
            ),
            _moneyMetricRow(
              label: 'Прибыль от реализации на 1 работника',
              result: l.operatingProfitPerEmployee,
            ),
            _moneyMetricRow(
              label: 'Чистая прибыль на 1 работника',
              result: l.netProfitPerEmployee,
            ),
            const Divider(height: AppSpacing.md),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Индексы и правило опережения',
                    style: AppTextStyles.titleSmall,
                  ),
                ),
                _helpButton(context, '4.1'),
              ],
            ),
            _metricRow(
              label: 'Индекс производительности (Iпт)',
              result: l.productivityIndexVsPrev,
              formatter: (v) => _comma(v, 3),
              subtitle: l.productivityIndexVsPrev.isDefined
                  ? 'К предыдущему закрытому месяцу'
                  : null,
            ),
            _metricRow(
              label: 'Индекс средней зарплаты (Iзп)',
              result: l.wageIndexVsPrev,
              formatter: (v) => _comma(v, 3),
            ),
            _metricRow(
              label: 'Коэффициент опережения (Iпт / Iзп)',
              result: l.advanceRatio,
              formatter: (v) => _comma(v, 2),
              badge: advanceBadge,
              subtitle: l.advanceRatio.isDefined
                  ? (l.advanceRatio.valueOrThrow >= 1.0
                        ? 'Производительность опережает зарплату (снижение удельных затрат)'
                        : 'Зарплата растёт быстрее производительности')
                  : null,
            ),
            _moneyMetricRow(
              label: 'Относит. экономия ФОТ (F125)',
              result: l.relativePayrollSaving,
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildSolvencyTab(
    BuildContext context,
    EfficiencyReport report,
  ) {
    final s = report.solvency;
    final delta = report.deltaVsPrevious;

    return [
      SectionCard(
        title: 'Платёжеспособность по методике РБ',
        titleMaxLines: 2,
        subtitle: 'Коэффициенты Постановления Совмина РБ № 1672',
        trailing: _helpButton(context, '9.2'),
        child: Column(
          children: [
            _metricRow(
              label: 'К1 · Текущая ликвидность',
              result: s.k1CurrentLiquidity,
              formatter: (v) => _comma(v, 2),
              subtitle: 'Ориентир: ≥ 1,50',
              badge: s.k1CurrentLiquidity.isDefined
                  ? _normBadge(
                      text: '≥ 1,50',
                      grade: s.k1CurrentLiquidity.valueOrThrow >= 1.50
                          ? _NormGrade.good
                          : (s.k1CurrentLiquidity.valueOrThrow >= 1.0
                                ? _NormGrade.warning
                                : _NormGrade.risk),
                    )
                  : null,
              deltaValue: delta?.k1Delta,
              deltaUnit: '',
              deltaDecimals: 2,
            ),
            _metricRow(
              label: 'Быстрая ликвидность',
              result: s.quickLiquidity,
              formatter: (v) => _comma(v, 2),
              subtitle: '(ОА − Запасы) / КО',
            ),
            _metricRow(
              label: 'Абсолютная ликвидность',
              result: s.absoluteLiquidity,
              formatter: (v) => _comma(v, 2),
              subtitle: 'Деньги / КО',
            ),
            _metricRow(
              label: 'К2 · Обеспеченность СОС',
              result: s.k2OwnWorkingCapital,
              formatter: (v) => _comma(v, 2),
              subtitle: 'Ориентир: ≥ 0,20 · (СК − ДА) / ОА',
              badge: s.k2OwnWorkingCapital.isDefined
                  ? _normBadge(
                      text: '≥ 0,20',
                      grade: s.k2OwnWorkingCapital.valueOrThrow >= 0.20
                          ? _NormGrade.good
                          : (s.k2OwnWorkingCapital.valueOrThrow >= 0.0
                                ? _NormGrade.warning
                                : _NormGrade.risk),
                    )
                  : null,
              deltaValue: delta?.k2Delta,
              deltaUnit: '',
              deltaDecimals: 2,
            ),
            _metricRow(
              label: 'К3 · Обязательства к активам',
              result: s.k3LiabilitiesToAssets,
              formatter: (v) => _comma(v, 2),
              subtitle: 'Ориентир: ≤ 0,85 · (ДО + КО) / Активы',
              badge: s.k3LiabilitiesToAssets.isDefined
                  ? _normBadge(
                      text: '≤ 0,85',
                      grade: s.k3LiabilitiesToAssets.valueOrThrow <= 0.85
                          ? _NormGrade.good
                          : _NormGrade.risk,
                    )
                  : null,
            ),
            _metricRow(
              label: 'Автономия (СК / Активы)',
              result: s.autonomyRatio,
              formatter: (v) => _comma(v, 2),
              subtitle: 'Ориентир: ≥ 0,50',
              badge: s.autonomyRatio.isDefined
                  ? _normBadge(
                      text: '≥ 0,50',
                      grade: s.autonomyRatio.valueOrThrow >= 0.50
                          ? _NormGrade.good
                          : (s.autonomyRatio.valueOrThrow >= 0.35
                                ? _NormGrade.warning
                                : _NormGrade.risk),
                    )
                  : null,
            ),
            const Divider(height: AppSpacing.md),
            _metricRow(
              label: 'Долговая нагрузка (D / E)',
              result: s.debtToEquity,
              formatter: (v) => _comma(v, 2),
            ),
            _metricRow(
              label: 'Маневренность собственного капитала',
              result: s.equityManeuverability,
              formatter: (v) => _comma(v, 2),
              subtitle: 'СОС / СК',
            ),
            _metricRow(
              label: 'Эффект финансового рычага (ЭФР · год. экв.)',
              result: s.financialLeverageEffect,
              formatter: (v) => '${v >= 0 ? '+' : ''}${_comma(v, 2)} п.п.',
              subtitle: '(1 − 0,20) × (ROA_EBIT − r) × (ЗК / СК)',
            ),
            _metricRow(
              label: 'Покрытие процентов (ICR)',
              result: s.interestCoverageRatio,
              formatter: (v) => '${_comma(v, 2)}×',
              subtitle: 'Преал / Проценты к уплате',
            ),
            ValueRow(
              label: 'EBITDA',
              value: formatMoney(s.ebitda),
              subtitle: 'Прибыль от реализации + Амортизация',
            ),
            _metricRow(
              label: 'Налоговая нагрузка',
              result: s.taxBurdenPercent,
              formatter: (v) => '${_comma(v, 1)}%',
              subtitle: '(НДС + налог на прибыль + ФСЗН + БГС) / В',
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      const StatusBanner(
        type: StatusBannerType.info,
        message:
            'Ориентиры по методике РБ для пищевой промышленности (учебная модель)',
      ),
    ];
  }

  List<Widget> _buildProductsTab(
    BuildContext context,
    EfficiencyReport report,
  ) {
    return [
      ProductEfficiencyCard(
        products: report.products,
        onHelpTap: () => _openLesson(context, '5.2'),
      ),
    ];
  }

  Widget _metricRow({
    required String label,
    required FormulaResult<double> result,
    required String Function(double value) formatter,
    String? subtitle,
    Widget? badge,
    double? deltaValue,
    String deltaUnit = '',
    int deltaDecimals = 1,
    bool higherIsBetter = true,
  }) {
    final String valueText;
    final String? effectiveSubtitle;
    switch (result) {
      case FormulaValue(:final value):
        valueText = formatter(value);
        effectiveSubtitle = subtitle;
      case FormulaUndefined(:final reason):
        valueText = '—';
        effectiveSubtitle = reason;
    }

    String? deltaText;
    bool? isDeltaPositive;
    if (deltaValue != null && deltaValue.abs() >= 0.005) {
      final sign = deltaValue > 0 ? '+' : '−';
      deltaText = '$sign${_comma(deltaValue.abs(), deltaDecimals)}$deltaUnit';
      isDeltaPositive = higherIsBetter ? deltaValue > 0 : deltaValue < 0;
    }

    if (badge == null) {
      return ValueRow(
        label: label,
        value: valueText,
        subtitle: effectiveSubtitle,
        delta: deltaText,
        isDeltaPositive: isDeltaPositive,
      );
    }

    return ValueRow(
      label: label,
      subtitle: effectiveSubtitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            valueText,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (deltaText != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6.0,
                vertical: 2.0,
              ),
              decoration: BoxDecoration(
                color:
                    (isDeltaPositive == true
                            ? AppColors.primary
                            : (isDeltaPositive == false
                                  ? AppColors.danger
                                  : AppColors.textSecondary))
                        .withAlpha(25),
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: Text(
                deltaText,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDeltaPositive == true
                      ? AppColors.primary
                      : (isDeltaPositive == false
                            ? AppColors.danger
                            : AppColors.textSecondary),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(width: AppSpacing.xs),
          badge,
        ],
      ),
    );
  }

  Widget _moneyMetricRow({
    required String label,
    required FormulaResult<Money> result,
    String? subtitle,
  }) {
    final String valueText;
    final String? effectiveSubtitle;
    switch (result) {
      case FormulaValue(:final value):
        valueText = formatMoney(value);
        effectiveSubtitle = subtitle;
      case FormulaUndefined(:final reason):
        valueText = '—';
        effectiveSubtitle = reason;
    }

    return ValueRow(
      label: label,
      value: valueText,
      subtitle: effectiveSubtitle,
    );
  }

  Widget _normBadge({required String text, required _NormGrade grade}) {
    final Color bg;
    final Color fg;
    switch (grade) {
      case _NormGrade.good:
        bg = AppColors.primaryLight;
        fg = AppColors.primaryDark;
      case _NormGrade.warning:
        bg = AppColors.warningLight;
        fg = AppColors.warningDark;
      case _NormGrade.risk:
        bg = AppColors.dangerLight;
        fg = AppColors.dangerDark;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Text(
        text,
        style: AppTextStyles.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _helpButton(BuildContext context, String lessonId) {
    return IconButton(
      icon: const Icon(
        Icons.help_outline_rounded,
        size: 20,
        color: AppColors.primary,
      ),
      tooltip: 'Открыть урок',
      onPressed: () => _openLesson(context, lessonId),
    );
  }

  void _openLesson(BuildContext context, String lessonId) {
    GoRouter.maybeOf(context)?.push('/book/lesson?id=$lessonId');
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRoutePaths.analytics);
    }
  }

  String _comma(double value, int decimals) {
    final fixed = value.toStringAsFixed(decimals);
    final threshold = decimals == 0
        ? 0.5
        : (decimals == 1 ? 0.05 : (decimals == 2 ? 0.005 : 0.0005));
    final normalized = fixed.startsWith('-') && value.abs() < threshold
        ? fixed.substring(1)
        : fixed;
    return normalized.replaceAll('.', ',');
  }
}

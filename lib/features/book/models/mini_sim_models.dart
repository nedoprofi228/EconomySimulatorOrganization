import '../../../engine/formulas/result.dart';

/// Тип графика для мини-симуляции.
enum MiniSimChartType { line, bar, waterfall }

/// Точка данных для графика мини-симуляции.
class MiniSimChartPoint {
  final double x;
  final double y;
  final String? label;

  const MiniSimChartPoint({required this.x, required this.y, this.label});
}

/// Данные графика мини-симуляции.
class MiniSimChartData {
  final MiniSimChartType type;
  final String title;
  final String xLabel;
  final String yLabel;
  final List<MiniSimChartPoint> series1;
  final List<MiniSimChartPoint>? series2;
  final double? verticalMarkerX;
  final String? verticalMarkerLabel;
  final double? horizontalMarkerY;
  final String? horizontalMarkerLabel;
  final double? lossZoneStartX;
  final double? lossZoneEndX;

  const MiniSimChartData({
    required this.type,
    required this.title,
    required this.xLabel,
    required this.yLabel,
    required this.series1,
    this.series2,
    this.verticalMarkerX,
    this.verticalMarkerLabel,
    this.horizontalMarkerY,
    this.horizontalMarkerLabel,
    this.lossZoneStartX,
    this.lossZoneEndX,
  });
}

/// Входной параметр мини-симуляции (ползунок/степпер).
class MiniSimInput {
  final String key;
  final String label;
  final String unit;
  final double min;
  final double max;
  final double step;
  final double defaultValue;
  final String? fromEnterpriseField;

  const MiniSimInput({
    required this.key,
    required this.label,
    required this.unit,
    required this.min,
    required this.max,
    required this.step,
    required this.defaultValue,
    this.fromEnterpriseField,
  });
}

/// Выходной показатель мини-симуляции.
class MiniSimOutput {
  final String key;
  final String label;
  final String unit;
  final String formulaId;
  final String? format;

  const MiniSimOutput({
    required this.key,
    required this.label,
    required this.unit,
    required this.formulaId,
    this.format,
  });
}

/// Граничный случай (когда модель/формула не действует).
class MiniSimEdgeCase {
  final bool Function(Map<String, double> inputs) condition;
  final String message;

  const MiniSimEdgeCase({required this.condition, required this.message});
}

/// Экономический вывод мини-симуляции.
class MiniSimConclusion {
  final bool Function(
    Map<String, double> inputs,
    Map<String, FormulaResult<dynamic>> outputs,
  )
  condition;
  final String Function(
    Map<String, double> inputs,
    Map<String, FormulaResult<dynamic>> outputs,
  )
  textBuilder;

  const MiniSimConclusion({required this.condition, required this.textBuilder});
}

/// Описание интерактивной мини-симуляции (docs/BOOK.md §2).
class MiniSimDefinition {
  final String id;
  final String lessonId;
  final String title;
  final String subtitle;
  final List<MiniSimInput> inputs;
  final List<MiniSimOutput> outputs;
  final Map<String, FormulaResult<dynamic>> Function(Map<String, double> inputs)
  calculate;
  final MiniSimChartData? Function(
    Map<String, double> inputs,
    Map<String, FormulaResult<dynamic>> outputs,
  )?
  buildChart;
  final List<MiniSimConclusion> conclusions;
  final List<MiniSimEdgeCase> edgeCases;

  const MiniSimDefinition({
    required this.id,
    required this.lessonId,
    required this.title,
    required this.subtitle,
    required this.inputs,
    required this.outputs,
    required this.calculate,
    this.buildChart,
    required this.conclusions,
    required this.edgeCases,
  });
}

import '../../../features/book/models/book_models.dart';
import 'l01_cost_price.dart';
import 'l01_1_organization_goals.dart';
import 'l01_2_legal_forms.dart';
import 'l01_3_resources_structure.dart';
import 'l02_break_even.dart';
import 'l02_1_fixed_assets_movement.dart';
import 'l02_3_equipment_efficiency_to.dart';
import 'l03_price_elasticity.dart';
import 'l03_1_working_capital_composition.dart';
import 'l03_3_purchasing_rop_eoq.dart';
import 'l04_fixed_assets.dart';
import 'l04_1_staff_turnover.dart';
import 'l05_working_capital.dart';
import 'l05_1_spoilage.dart';
import 'l05_2_bottleneck.dart';
import 'l05_3_materials.dart';
import 'l06_labor_payroll.dart';
import 'l06_1_cost_classification.dart';
import 'l06_3_cost_calculation.dart';
import 'l07_profit.dart';
import 'l07_1_pricing_methods.dart';
import 'l08_liquidity.dart';
import 'l08_3_taxes_rb.dart';
import 'l08_4_profitability_system.dart';
import 'l09_investments.dart';
import 'l09_2_financial_stability.dart';
import 'l10_2_loans_annuity.dart';
import 'l11_1_business_risks.dart';
import 'l11_2_insolvency_anticrisis.dart';
import 'l12_1_dynamics_indices.dart';
import 'l12_2_factor_analysis.dart';
import 'l12_3_scenario_analysis.dart';

export 'l01_cost_price.dart';
export 'l01_1_organization_goals.dart';
export 'l01_2_legal_forms.dart';
export 'l01_3_resources_structure.dart';
export 'l02_break_even.dart';
export 'l02_1_fixed_assets_movement.dart';
export 'l02_3_equipment_efficiency_to.dart';
export 'l03_price_elasticity.dart';
export 'l03_1_working_capital_composition.dart';
export 'l03_3_purchasing_rop_eoq.dart';
export 'l04_fixed_assets.dart';
export 'l04_1_staff_turnover.dart';
export 'l05_working_capital.dart';
export 'l05_1_spoilage.dart';
export 'l05_2_bottleneck.dart';
export 'l05_3_materials.dart';
export 'l06_labor_payroll.dart';
export 'l06_1_cost_classification.dart';
export 'l06_3_cost_calculation.dart';
export 'l07_profit.dart';
export 'l07_1_pricing_methods.dart';
export 'l08_liquidity.dart';
export 'l08_3_taxes_rb.dart';
export 'l08_4_profitability_system.dart';
export 'l09_investments.dart';
export 'l09_2_financial_stability.dart';
export 'l10_2_loans_annuity.dart';
export 'l11_1_business_risks.dart';
export 'l11_2_insolvency_anticrisis.dart';
export 'l12_1_dynamics_indices.dart';
export 'l12_2_factor_analysis.dart';
export 'l12_3_scenario_analysis.dart';

/// Все 9 канонических уроков MVP экономической книги (docs/BOOK.md §3).
const List<Lesson> kAllMvpLessons = [
  kLessonL01,
  kLessonL02,
  kLessonL03,
  kLessonL04,
  kLessonL05,
  kLessonL06,
  kLessonL07,
  kLessonL08,
  kLessonL09,
];

/// Уроки расширения Stage 2 (B02–B07).
const List<Lesson> kStage2Lessons = [
  // B06: Раздел 1 Основы организации
  kLesson11,
  kLesson12,
  kLesson13,

  // B06: Раздел 2 Основные средства
  kLesson21,
  kLesson23,

  // B06: Раздел 4 Персонал
  kLesson41,

  // B02: Раздел 5 Производство
  kLesson51,
  kLesson52,
  kLesson53,

  // B03: Раздел 3 Оборотные средства и закупки
  kLesson31,
  kLesson33,

  // B04: Разделы 6-7 Затраты и ценообразование
  kLesson61,
  kLesson63,
  kLesson71,

  // B05: Разделы 8-10 Налоги, баланс и кредиты
  kLesson83,
  kLesson84,
  kLesson92,
  kLesson102,

  // B07: Раздел 11 Риски и антикризис
  kLesson111,
  kLesson112,

  // B07: Раздел 12 Экономический анализ
  kLesson121,
  kLesson122,
  kLesson123,
];

/// Все доступные уроки книги (объединение MVP и уроков Stage 2).
final List<Lesson> kAllLessons = [...kAllMvpLessons, ...kStage2Lessons];

/// Словарь уроков по уникальному идентификатору.
final Map<String, Lesson> kLessonsCatalog = {
  for (final lesson in kAllLessons) lesson.id: lesson,
};

/// Получить урок по ID (поддерживает как 'L01_cost_price', так и сокращённые 'L01' или номера '6.2').
Lesson? getLessonById(String? id) {
  if (id == null || id.isEmpty) return null;
  if (kLessonsCatalog.containsKey(id)) {
    return kLessonsCatalog[id];
  }
  for (final lesson in kAllLessons) {
    if (lesson.id.toLowerCase() == id.toLowerCase() ||
        lesson.id.startsWith('${id}_') ||
        lesson.number == id) {
      return lesson;
    }
  }
  return null;
}

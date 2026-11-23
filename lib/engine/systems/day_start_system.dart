import 'dart:math' as math;
import '../model/employee.dart';
import '../model/enterprise.dart';
import 'base_system.dart';
import 'payroll_system.dart';
import 'tax_system.dart';

/// Подсистема 1: Начало дня (применение решений, отложенных эффектов, инфляция, наём и автозаказ сырья).
class DayStartSystem implements SimulationSubsystem {
  const DayStartSystem();

  @override
  String get name => 'DayStart';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Сброс годовой базы налогов 1 января нового года (§4, §5.2)
    if (enterprise.currentDate.month == 1 &&
        enterprise.currentDate.day == 1 &&
        dayIndex > 0) {
      const PayrollSystem().resetYearlyTaxBase(enterprise);
      const TaxSystem().resetYearlyTaxBase(enterprise);
    }

    // 2. Ежемесячная инфляция 1-го числа месяца (§1, §10, F03)
    if (enterprise.currentDate.day == 1) {
      final monthsElapsed =
          (enterprise.currentDate.year - 2026) * 12 +
          (enterprise.currentDate.month - 1);
      if (monthsElapsed <= 0) {
        enterprise.inflationMultiplier = 1.0;
      } else {
        final rate = enterprise.settings.simulation.purchaseInflationYearly;
        enterprise.inflationMultiplier = math
            .pow(1.0 + rate, monthsElapsed / 12.0)
            .toDouble();
      }
    }

    // 3. Активация отложенного найма сотрудников (выход на работу через 7 дней, §5.4, F04)
    if (enterprise.pendingHires.isNotEmpty) {
      final ready = enterprise.pendingHires
          .where((h) => h.startDate.compareTo(enterprise.currentDate) <= 0)
          .toList();
      for (final h in ready) {
        enterprise.employees.add(
          EmployeeState(
            id: 'emp_${enterprise.nextEmployeeId++}',
            position: h.position,
            monthlySalary: h.monthlySalary,
            schedule: h.schedule,
            departmentAccountCode: h.departmentAccountCode,
          ),
        );
      }
      enterprise.pendingHires.removeWhere((h) => ready.contains(h));
    }

    if (enterprise.isAutoOrderEnabled) {
      _checkAutoOrders(enterprise);
    }
  }

  void _checkAutoOrders(Enterprise enterprise) {
    for (final material in enterprise.preset.materials) {
      // Суммарный среднедневной расход материала по актуальному плану производства (§11.1, §11.2, F03)
      var dailyConsumption = 0.0;
      for (final product in enterprise.preset.products) {
        final plan =
            enterprise.productionPlan[product.id] ??
            product.dailyProductionPlan;
        final norms = enterprise.preset.consumptionNorms[product.id] ?? {};
        final norm = norms[material.id] ?? 0.0;
        dailyConsumption += plan * norm;
      }

      if (dailyConsumption <= 0.0) continue;

      // Точка заказа = (срок поставки + страховой запас 2 дня) * среднедневной расход (§8)
      final rop = (material.deliveryDays + 2) * dailyConsumption;

      final currentStock = enterprise.materialStock[material.id] ?? 0.0;
      final onOrder = enterprise.materialOnOrder(material.id);
      final totalAvailable = currentStock + onOrder;

      // Если суммарный запас (склад + в пути) опустился до или ниже точки заказа:
      if (totalAvailable <= rop) {
        // Объём заказа — до запаса на 7 дней, но не меньше минимальной партии (§8)
        final targetStock = 7.0 * dailyConsumption;
        final deficit = targetStock - totalAvailable;
        var orderQty = deficit > material.minBatch
            ? deficit
            : material.minBatch;
        orderQty = (orderQty * 10).round() / 10.0;

        enterprise.orderMaterial(materialId: material.id, quantity: orderQty);
      }
    }
  }
}

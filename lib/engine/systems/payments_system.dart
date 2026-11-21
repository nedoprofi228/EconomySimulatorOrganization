import '../accounting/accounts.dart';
import '../model/enterprise.dart';
import 'base_system.dart';
import 'payroll_system.dart';
import 'tax_system.dart';

/// Подсистема 8: Платежи по календарю (аренда, коммунальные, поставщики, зарплата, налоги, кредит).
class PaymentsSystem implements SimulationSubsystem {
  const PaymentsSystem();

  @override
  String get name => 'Payments';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Выплаты по заработной плате (аванс 20-го, расчет и налоги 5-го) (§5, T24)
    const PayrollSystem().processPayments(enterprise, dayIndex, seed);

    // 2. Уплата НДС и налога на прибыль 22-го числа (§3, §4, T25)
    const TaxSystem().processPayments(enterprise, dayIndex, seed);

    // 3. Оплата поставщикам по наступившим срокам оплаты (§2, §11.3)
    for (final order in enterprise.orders) {
      if (!order.isPaid &&
          order.paymentDueDate.compareTo(enterprise.currentDate) <= 0) {
        order.isPaid = true;

        final material = enterprise.preset.materials.firstWhere(
          (m) => m.id == order.materialId,
        );

        // Проводка: Дт 60 Кт 51 — Оплата поставщику сырья
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a60,
          credit: Account.a51,
          amount: order.totalCostGross,
          description: 'Оплата поставщику: ${material.name}',
          tags: ['payment', 'supplier', order.materialId],
        );
      }
    }
  }
}

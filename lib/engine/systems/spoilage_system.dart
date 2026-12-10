import '../accounting/accounts.dart';
import '../model/enterprise.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема 7: Списание (порча непроданной скоропортящейся продукции в конце дня).
class SpoilageSystem implements SimulationSubsystem {
  const SpoilageSystem();

  @override
  String get name => 'Spoilage';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    enterprise.dailySpoilage.clear();

    // Для предприятий с нескоропортящейся продукцией (мебель, одежда)
    // непроданная ГП остаётся на складе (сч. 43) и не списывается в конце дня.
    if (!enterprise.preset.isFinishedGoodsPerishable) {
      for (final product in enterprise.preset.products) {
        enterprise.dailySpoilage[product.id] = 0;
      }
      return;
    }

    for (final product in enterprise.preset.products) {
      final remaining = enterprise.finishedGoodsStock[product.id] ?? 0;
      enterprise.dailySpoilage[product.id] = remaining;

      if (remaining <= 0) continue;
      enterprise.monthlySpoiled += remaining;

      final bookVal =
          enterprise.finishedGoodsBookValue[product.id] ?? Money.zero;

      enterprise.finishedGoodsStock[product.id] = 0;
      enterprise.finishedGoodsBookValue[product.id] = Money.zero;

      if (bookVal > Money.zero) {
        // Дт 90.Списания Кт 43 — Списание порчи непроданной выпечки (§2)
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a90Spoilage,
          credit: Account.a43,
          amount: bookVal,
          description:
              'Списание непроданной продукции (порча): ${product.name} ($remaining шт)',
          tags: ['spoilage', product.id],
        );
      }
    }
  }
}

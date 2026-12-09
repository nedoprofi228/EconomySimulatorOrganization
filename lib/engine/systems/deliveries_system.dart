import '../accounting/accounts.dart';
import '../model/enterprise.dart';
import '../model/material_lot.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема 2: Поставки (оприходование прибывшего сырья, входной НДС, долг поставщику).
class DeliveriesSystem implements SimulationSubsystem {
  const DeliveriesSystem();

  @override
  String get name => 'Deliveries';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    for (final order in enterprise.orders) {
      if (!order.isDelivered &&
          order.deliveryDate.compareTo(enterprise.currentDate) <= 0) {
        order.isDelivered = true;

        // 1. Увеличиваем физический складской остаток и балансовую стоимость сырья
        enterprise.materialStock[order.materialId] =
            (enterprise.materialStock[order.materialId] ?? 0.0) +
            order.quantity;
        enterprise.materialBookValue[order.materialId] =
            (enterprise.materialBookValue[order.materialId] ?? Money.zero) +
            order.totalCostNet;

        final shelfLife = kPerishableShelfLifeDays[order.materialId];
        if (enterprise.settings.realism.perishableMaterials &&
            shelfLife != null &&
            order.quantity > 0) {
          enterprise.materialLots.add(
            MaterialLot(
              materialId: order.materialId,
              qty: order.quantity,
              totalCostNet: order.totalCostNet,
              receivedDayIndex: dayIndex,
              shelfLifeDays: shelfLife,
            ),
          );
        }

        final material = enterprise.preset.materials.firstWhere(
          (m) => m.id == order.materialId,
        );

        // 2. Бухгалтерские проводки поступления сырья и входного НДС (§2):
        // Дт 10 Кт 60 — Поступило сырьё (без НДС)
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a10,
          credit: Account.a60,
          amount: order.totalCostNet,
          description: 'Поступление сырья: ${material.name}',
          tags: ['purchase', 'raw_material', order.materialId],
        );

        // Дт 18 Кт 60 — Входной НДС по сырью (в РБ — сч. 18!)
        if (order.vatAmount > Money.zero) {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a18,
            credit: Account.a60,
            amount: order.vatAmount,
            description: 'Входной НДС по сырью: ${material.name}',
            tags: ['purchase', 'vat', order.materialId],
          );
        }
      }
    }
  }
}

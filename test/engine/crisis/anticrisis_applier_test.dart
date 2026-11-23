import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/crisis/anticrisis_applier.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('F06: AnticrisisApplier tests', () {
    late Simulation sim;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: false);
    });

    test(
      'getAvailableMeasures returns all 6 measures with initial availability',
      () {
        final measures = AnticrisisApplier.getAvailableMeasures(sim.enterprise);
        expect(measures.length, equals(6));

        final ids = measures.map((m) => m.id).toSet();
        expect(
          ids,
          equals({
            'overdraft',
            'supplier_deferral',
            'reduce_plan',
            'clearance_sale',
            'sell_equipment',
            'cut_cleaner',
          }),
        );

        final overdraft = measures.firstWhere((m) => m.id == 'overdraft');
        expect(overdraft.isAvailable, isTrue);

        final cleaner = measures.firstWhere((m) => m.id == 'cut_cleaner');
        expect(cleaner.isAvailable, isTrue);

        final proofer = measures.firstWhere((m) => m.id == 'sell_equipment');
        expect(proofer.isAvailable, isTrue);
      },
    );

    test(
      'sell_equipment writes off 01 and 02, preserves balance, becomes unavailable',
      () {
        final ent = sim.enterprise;

        // Накопим некоторую амортизацию на 02 для расстойки перед списанием
        ent.ledger.post(
          date: ent.currentDate,
          debit: Account.a20,
          credit: Account.a02,
          amount: const Money(100000),
          description: 'Начисленная амортизация расстойки',
          tags: ['depreciation'],
        );

        expect(ent.equipment.any((e) => e.id == 'proofer'), isTrue);

        // Применяем меру продажи расстойки
        AnticrisisApplier.applyMeasure(
          enterprise: ent,
          measureId: 'sell_equipment',
        );

        // Проверяем, что расстойка удалена из ОС
        expect(ent.equipment.any((e) => e.id == 'proofer'), isFalse);
        expect(ent.equipmentCapacityMultipliers['proofer'], equals(0.50));

        // Баланс сошёлся
        final bs = generateBalanceSheet(ent.ledger, asOf: ent.currentDate);
        expect(bs.isBalanced, isTrue);

        // Теперь мера недоступна
        final measuresAfter = AnticrisisApplier.getAvailableMeasures(ent);
        final prooferAfter = measuresAfter.firstWhere(
          (m) => m.id == 'sell_equipment',
        );
        expect(prooferAfter.isAvailable, isFalse);

        // Повторное применение не бросает исключений и ничего не меняет
        final postingsCount = ent.ledger.postings.length;
        AnticrisisApplier.applyMeasure(
          enterprise: ent,
          measureId: 'sell_equipment',
        );
        expect(ent.ledger.postings.length, equals(postingsCount));
      },
    );

    test('cut_cleaner cuts cleaner with severance, cannot be cut twice', () {
      final ent = sim.enterprise;

      final initialEmployeesCount = ent.employees.length;
      expect(
        ent.employees.any((e) => e.position.toLowerCase().contains('убор')),
        isTrue,
      );

      // Применяем сокращение уборщика
      AnticrisisApplier.applyMeasure(enterprise: ent, measureId: 'cut_cleaner');

      expect(ent.employees.length, equals(initialEmployeesCount - 1));
      expect(
        ent.employees.any((e) => e.position.toLowerCase().contains('убор')),
        isFalse,
      );

      // Баланс сошёлся
      final bs = generateBalanceSheet(ent.ledger, asOf: ent.currentDate);
      expect(bs.isBalanced, isTrue);

      // Теперь мера недоступна
      final measuresAfter = AnticrisisApplier.getAvailableMeasures(ent);
      final cleanerAfter = measuresAfter.firstWhere(
        (m) => m.id == 'cut_cleaner',
      );
      expect(cleanerAfter.isAvailable, isFalse);

      // Повторное применение ничего не делает
      final postingsCount = ent.ledger.postings.length;
      AnticrisisApplier.applyMeasure(enterprise: ent, measureId: 'cut_cleaner');
      expect(ent.ledger.postings.length, equals(postingsCount));
    });

    test(
      'applyMeasuresToSimulation records decisions in simulation.decisions',
      () {
        expect(sim.decisions, isEmpty);

        AnticrisisApplier.applyMeasuresToSimulation(sim, [
          'overdraft',
          'supplier_deferral',
        ]);

        expect(sim.enterprise.isOverdraftEnabled, isTrue);
        expect(sim.enterprise.extraSupplierDeferralDays['flour'], equals(14));
        expect(sim.decisions.length, equals(2));
        expect(sim.decisions[0], isA<ApplyAnticrisisDecision>());
        expect(
          (sim.decisions[0] as ApplyAnticrisisDecision).measureId,
          equals('overdraft'),
        );
        expect(
          (sim.decisions[1] as ApplyAnticrisisDecision).measureId,
          equals('supplier_deferral'),
        );
      },
    );
  });
}

import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/model/employee.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/day_start_system.dart';
import 'package:economic_lab/engine/systems/demand_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('F03: Resources, Production, Demand, Inflation, Auto-order', () {
    test('При поломке печи dailyOvenCapacity == 0 и выпуск равен 0', () {
      final sim = Simulation.fromPreset();
      sim.enterprise.brokenEquipment.add('oven');

      sim.step();

      expect(sim.enterprise.dailyOvenCapacity, equals(0.0));
      for (final p in sim.enterprise.preset.products) {
        expect(
          sim.enterprise.lastDailyProduction[p.id],
          equals(0),
          reason: 'Выпуск ${p.name} должен быть 0 при сломанной печи',
        );
      }
    });

    test(
      'При поломке расстойки dailyOvenCapacity == 330.0 (снижение на 50%)',
      () {
        final sim = Simulation.fromPreset();
        sim.enterprise.brokenEquipment.add('proofer');

        sim.step();

        expect(
          sim.enterprise.dailyOvenCapacity,
          equals(330.0),
          reason: 'Мощность печи 660 снижается на 50% при поломке расстойки',
        );
      },
    );

    test(
      'При увольнении 1 пекаря (остался 1) dailyLaborLimitMinutes == 660.0',
      () {
        final sim = Simulation.fromPreset();
        // Настраиваем штат с 2 пекарями
        sim.enterprise.employees.removeWhere(
          (e) =>
              e.position.toLowerCase() == 'пекарь' ||
              e.id.toLowerCase().contains('baker'),
        );
        sim.enterprise.employees.add(
          EmployeeState(
            id: 'baker_1',
            position: 'Пекарь',
            monthlySalary: const Money(150000),
            schedule: '11 ч',
            departmentAccountCode: '20',
          ),
        );
        sim.enterprise.employees.add(
          EmployeeState(
            id: 'baker_2',
            position: 'Пекарь',
            monthlySalary: const Money(150000),
            schedule: '11 ч',
            departmentAccountCode: '20',
          ),
        );

        // Увольняем 1 пекаря (остаётся 1)
        sim.enterprise.employees.removeWhere((e) => e.id == 'baker_2');

        sim.step();

        expect(
          sim.enterprise.dailyLaborLimitMinutes,
          equals(660.0),
          reason: '1 пекарь на смене = 660 минут труда',
        );
      },
    );

    test(
      'При изменении плана выпуска в productionPlan автозаказ заказывает сырьё под новый план, а не старый',
      () {
        final sim = Simulation.fromPreset();
        sim.enterprise.isAutoOrderEnabled = true;
        sim.enterprise.orders.clear();

        // Обнуляем муку, чтобы вызвать автозаказ
        sim.enterprise.materialStock['flour'] = 0.0;

        // Повышаем план батона с 295 до 500 шт/день
        sim.enterprise.productionPlan['baton'] = 500;

        const DayStartSystem().step(sim.enterprise, 1, 42);

        expect(sim.enterprise.orders, isNotEmpty);
        final flourOrder = sim.enterprise.orders.firstWhere(
          (o) => o.materialId == 'flour',
        );

        // При плане 500 батонов: 500*0.26 + 250*0.06 + 105*0.035 = 148.675 кг/день.
        // Запас на 7 дней = 7 * 148.675 = 1 040.7 кг.
        // Со старым планом 295 батонов заказ был бы 667.6 кг.
        expect(
          flourOrder.quantity,
          greaterThan(1000.0),
          reason:
              'Объём автозаказа рассчитан по новому плану (500 шт), а не старому (295 шт)',
        );
      },
    );

    test('Спрос меняется при установке elasticityMultipliers[baton] = 1.5', () {
      final sim = Simulation.fromPreset();
      // Устанавливаем цену выше базовой (3.00 Br вместо 2.10 Br)
      sim.enterprise.retailPrices['baton'] = const Money(300);

      // 1. Спрос со стандартной эластичностью (-0.8)
      const DemandSystem().step(sim.enterprise, 1, 42);
      final normalDemand = sim.enterprise.dailyDemand['baton']!;

      // 2. Спрос с увеличенной эластичностью (-0.8 * 1.5 = -1.2)
      sim.enterprise.elasticityMultipliers['baton'] = 1.5;
      const DemandSystem().step(sim.enterprise, 1, 42);
      final elasticDemand = sim.enterprise.dailyDemand['baton']!;

      expect(
        elasticDemand,
        lessThan(normalDemand),
        reason:
            'При повышении цены товар с большей эластичностью теряет больше спроса',
      );
    });

    test(
      'Инфляция: через 12 месяцев enterprise.inflationMultiplier равен 1.06 (при ставке 6% годовых), и аренда/коммунальные списываются с учётом инфляции',
      () {
        final sim = Simulation.fromPreset();
        expect(sim.enterprise.inflationMultiplier, equals(1.0));

        // Прогоняем 365 дней — до 1 января 2027 года
        sim.runDays(365);
        expect(sim.currentDate, equals(const SimDate(2027, 1, 1)));

        // Выполняем шаг 1 января 2027 года, где в DayStartSystem применяется инфляция за 12 месяцев
        sim.step();
        expect(sim.currentDate, equals(const SimDate(2027, 1, 2)));

        // Ровно через 12 месяцев множитель инфляции равен 1.06 (при ставке 6% годовых)
        expect(
          sim.enterprise.inflationMultiplier,
          closeTo(1.06, 0.001),
          reason:
              'Инфляция за 12 месяцев при ставке 6% годовых должна быть 1.06',
        );

        // Прогоняем дни 2, 3, 4 и 5 января 2027 года (4 шага)
        sim.runDays(4);
        expect(sim.currentDate, equals(const SimDate(2027, 1, 6)));

        // 5 января 2027 года списывается аренда
        // Базовая сумма аренды была 3 500 Br (350 000 коп.).
        // С учётом инфляции 1.06 сумма должна быть 3 710 Br (371 000 коп.).
        final rentPosting = sim.enterprise.ledger.postings.firstWhere(
          (p) =>
              p.date == const SimDate(2027, 1, 5) &&
              p.tags.contains('payment') &&
              p.description.contains('Аренда'),
        );
        expect(
          rentPosting.amount,
          const Money(371000),
          reason: 'Аренда с учётом инфляции 6% должна быть 3 710.00 Br',
        );
      },
    );
  });
}

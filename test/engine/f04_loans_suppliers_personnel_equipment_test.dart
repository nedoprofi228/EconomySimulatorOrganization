import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/decisions/decision_applier.dart';
import 'package:economic_lab/engine/model/employee.dart';
import 'package:economic_lab/engine/model/equipment.dart';
import 'package:economic_lab/engine/model/obligation.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/obligations_calendar.dart';
import 'package:test/test.dart';

void main() {
  group('F04: Loans, Suppliers, Personnel, Fixed Assets & ObligationsCalendar', () {
    test(
      '1. Early loan repayment recalculates monthly annuity on remaining months',
      () {
        final sim = Simulation.fromPreset();
        const applier = DecisionApplier();

        final initialLoan = sim.enterprise.loans.first;
        expect(
          initialLoan.remainingPrincipal,
          equals(const Money(3000000)),
        ); // 30 000 Br
        expect(
          initialLoan.monthlyAnnuity,
          equals(const Money(102533)),
        ); // 1 025.33 Br
        expect(sim.enterprise.loanPrincipal, equals(const Money(3000000)));

        // Досрочно гасим 10 000 Br
        applier.apply(
          sim.enterprise,
          const RepayLoanEarly(
            date: SimDate(2026, 1, 10),
            amount: Money(1000000), // 10 000 Br
          ),
        );

        expect(
          initialLoan.remainingPrincipal,
          equals(const Money(2000000)),
        ); // 20 000 Br
        expect(sim.enterprise.loanPrincipal, equals(const Money(2000000)));
        // Аннуитет для 20 000 Br на 36 месяцев под 14% годовых
        expect(initialLoan.monthlyAnnuity.kopecks, lessThan(102533));
        expect(
          initialLoan.monthlyAnnuity,
          equals(const Money(68355)),
        ); // 683.55 Br

        // Полное досрочное погашение
        applier.apply(
          sim.enterprise,
          const RepayLoanEarly(
            date: SimDate(2026, 1, 11),
            amount: Money(2000000),
          ),
        );

        expect(initialLoan.remainingPrincipal, equals(Money.zero));
        expect(initialLoan.monthlyAnnuity, equals(Money.zero));
        expect(initialLoan.remainingMonths, equals(0));
        expect(sim.enterprise.loanPrincipal, equals(Money.zero));
      },
    );

    test(
      '2. Taking a new loan creates LoanState, accrues daily interest, and is serviced on 5th',
      () {
        final sim = Simulation.fromPreset();
        const applier = DecisionApplier();

        // Берём новый краткосрочный кредит на 12 000 Br под 15% годовых на 12 месяцев
        applier.apply(
          sim.enterprise,
          const TakeLoan(
            date: SimDate(2026, 1, 2),
            amount: Money(1200000), // 12 000 Br
            termMonths: 12,
            annualRateBp: 1500, // 15%
          ),
        );

        expect(sim.enterprise.loans.length, equals(2));
        final newLoan = sim.enterprise.loans.last;
        expect(newLoan.accountCode, equals('66')); // краткосрочный <= 12 мес
        expect(newLoan.originalPrincipal, equals(const Money(1200000)));
        expect(newLoan.remainingPrincipal, equals(const Money(1200000)));
        expect(newLoan.annualRate, equals(0.15));
        expect(newLoan.totalTermMonths, equals(12));
        // Аннуитет 12 000 Br / 15% / 12 мес = 1 083.10 Br
        expect(newLoan.monthlyAnnuity, equals(const Money(108310)));

        // Проверяем суммарный остаток долга
        expect(sim.enterprise.loanPrincipal, equals(const Money(4200000)));

        // Проверяем проводку получения кредита
        final loanReceived = sim.enterprise.ledger.postings.firstWhere(
          (p) => p.tags.contains('credit_received'),
        );
        expect(loanReceived.debit, equals(Account.a51));
        expect(loanReceived.credit, equals(Account.a66));
        expect(loanReceived.amount, equals(const Money(1200000)));

        // Прогоняем до 5 января 2026 года (4 шага от 1 января: 1, 2, 3, 4 янв -> 5 янв)
        sim.runDays(4);
        expect(sim.currentDate, equals(const SimDate(2026, 1, 5)));

        // Выполняем шаг 5 января (день платежа по кредитам)
        sim.step();

        // Проверяем, что оба кредита обслужены:
        // Стартовый кредит (сч. 67)
        final startLoan = sim.enterprise.loans.first;
        expect(
          sim.enterprise.ledger.postings.any(
            (p) =>
                p.date == const SimDate(2026, 1, 5) &&
                p.tags.contains(startLoan.id) &&
                p.debit == Account.a67,
          ),
          isTrue,
        );
        // Новый кредит (сч. 66)
        expect(
          sim.enterprise.ledger.postings.any(
            (p) =>
                p.date == const SimDate(2026, 1, 5) &&
                p.tags.contains(newLoan.id) &&
                p.debit == Account.a66,
          ),
          isTrue,
        );
      },
    );

    test(
      '3. Overdue supplier order is marked isPaid upon obligation fulfillment and never paid twice',
      () {
        final sim = Simulation.fromPreset();

        // Размещаем заказ муки с отсрочкой
        final order = sim.enterprise.orderMaterial(
          materialId: 'flour',
          quantity: 500,
        );
        expect(order.isPaid, isFalse);

        // Искусственно создаём просроченное обязательство по этому заказу
        final obId = 'order_${order.id}';
        final ob = Obligation(
          id: obId,
          description: 'Оплата поставщику: Мука',
          type: ObligationType.supplierOrder,
          dueDate: sim.currentDate,
          originalAmount: order.totalCostGross,
        );
        sim.enterprise.obligations.add(ob);

        // Прогоняем шаг симуляции: обязательство погашается через _processOverdueObligations
        sim.step();

        expect(ob.isFullyPaid, isTrue);
        expect(
          order.isPaid,
          isTrue,
          reason:
              'При полном погашении обязательства order.isPaid должен стать true',
        );

        final postingsCount = sim.enterprise.ledger.postings
            .where(
              (p) =>
                  p.debit == Account.a60 &&
                  p.credit == Account.a51 &&
                  p.tags.contains(obId),
            )
            .length;
        expect(postingsCount, equals(1));

        // На следующем шаге повторная оплата не происходит
        sim.step();
        final postingsCountAfter = sim.enterprise.ledger.postings
            .where(
              (p) =>
                  p.debit == Account.a60 &&
                  p.credit == Account.a51 &&
                  p.tags.contains(obId),
            )
            .length;
        expect(
          postingsCountAfter,
          equals(1),
          reason: 'Заказ не должен оплачиваться дважды',
        );
      },
    );

    test(
      '4. Hiring employee costs 300 Br and takes 7 days; firing pays 1 month severance',
      () {
        final sim = Simulation.fromPreset();
        const applier = DecisionApplier();

        final initialCash = sim.enterprise.availableCash;
        final initialBakers = sim.enterprise.employees
            .where((e) => e.position == 'Пекарь')
            .length;
        expect(initialBakers, equals(4));

        // 1. Наём пекаря с окладом 1 500 Br 2 января 2026
        applier.apply(
          sim.enterprise,
          const HireEmployee(
            date: SimDate(2026, 1, 2),
            position: 'Пекарь',
            monthlySalary: Money(150000),
          ),
        );

        // Списаны затраты на подбор 300 Br (Дт 26 Кт 51)
        expect(
          sim.enterprise.availableCash,
          equals(initialCash - const Money(30000)),
        );
        expect(
          sim.enterprise.ledger.postings.any(
            (p) =>
                p.tags.contains('recruitment') &&
                p.debit == Account.a26 &&
                p.amount == const Money(30000),
          ),
          isTrue,
        );

        // В штате пока 4 пекаря, а в pendingHires — 1 заявка со стартом 9 января (2 янв + 7 дней)
        expect(
          sim.enterprise.employees.where((e) => e.position == 'Пекарь').length,
          equals(4),
        );
        expect(sim.enterprise.pendingHires.length, equals(1));
        expect(
          sim.enterprise.pendingHires.first.startDate,
          equals(const SimDate(2026, 1, 9)),
        );

        // Прогоняем 7 дней (до 8 января): пекарей всё ещё 4
        sim.runDays(7);
        expect(sim.currentDate, equals(const SimDate(2026, 1, 8)));
        expect(
          sim.enterprise.employees.where((e) => e.position == 'Пекарь').length,
          equals(4),
        );

        // Шаг 8 января завершается переходом на 9 января
        sim.step();
        expect(sim.currentDate, equals(const SimDate(2026, 1, 9)));

        // Шаг 9 января: DayStartSystem активирует нового пекаря
        sim.step();
        expect(
          sim.enterprise.employees.where((e) => e.position == 'Пекарь').length,
          equals(5),
        );
        expect(sim.enterprise.pendingHires.isEmpty, isTrue);

        // 2. Увольнение только что нанятого пекаря
        final hiredBaker = sim.enterprise.employees.last;
        final cashBeforeFire = sim.enterprise.availableCash;

        applier.apply(
          sim.enterprise,
          FireEmployee(date: sim.currentDate, employeeId: hiredBaker.id),
        );

        // Пекарей снова 4
        expect(
          sim.enterprise.employees.where((e) => e.position == 'Пекарь').length,
          equals(4),
        );

        // Выплачено выходное пособие в размере 1 оклада (1 500 Br = 150 000 коп.)
        expect(
          sim.enterprise.availableCash,
          equals(cashBeforeFire - const Money(150000)),
        );
        expect(
          sim.enterprise.ledger.postings.any(
            (p) =>
                p.tags.contains('severance') &&
                p.tags.contains('payment') &&
                p.amount == const Money(150000),
          ),
          isTrue,
        );
      },
    );

    test(
      '5. Dynamic equipment depreciation: sold equipment stops, new equipment starts next month',
      () {
        final sim = Simulation.fromPreset();

        // Удаляем тестомес из списка оборудования (продажа/списание)
        sim.enterprise.equipment.removeWhere((e) => e.id == 'mixer');

        // Добавляем новое купленное оборудование 15 января 2026 года
        sim.enterprise.equipment.add(
          EquipmentState(
            id: 'new_proofer',
            name: 'Новая расстойка',
            cost: const Money(1200000), // 12 000 Br
            usefulLifeYears: 5,
            commissionedDate: const SimDate(2026, 1, 15),
            monthlyDepreciation: const Money(20000), // 200 Br/мес
            residualValue: const Money(1200000),
            debitAccountCode: '26',
          ),
        );

        // Прогоняем до 31 января (30 шагов от 1 января -> 31 января)
        sim.runDays(30);
        expect(sim.currentDate, equals(const SimDate(2026, 1, 31)));

        // Шаг 31 января: начисление амортизации
        sim.step();

        // Тестомес не должен был амортизироваться
        expect(
          sim.enterprise.ledger.postings.any(
            (p) => p.tags.contains('depreciation') && p.tags.contains('mixer'),
          ),
          isFalse,
        );

        // Новое оборудование не должно амортизироваться в январе (введено в январе, амортизация с 1 февраля)
        expect(
          sim.enterprise.ledger.postings.any(
            (p) =>
                p.tags.contains('depreciation') &&
                p.tags.contains('new_proofer'),
          ),
          isFalse,
        );

        // Прогоняем до 28 февраля (27 шагов до 28 февраля)
        sim.runDays(27);
        expect(sim.currentDate, equals(const SimDate(2026, 2, 28)));

        // Шаг 28 февраля: начисление амортизации за февраль
        sim.step();

        // В феврале новая расстойка успешно амортизируется
        expect(
          sim.enterprise.ledger.postings.any(
            (p) =>
                p.date == const SimDate(2026, 2, 28) &&
                p.tags.contains('depreciation') &&
                p.tags.contains('new_proofer'),
          ),
          isTrue,
        );
      },
    );

    test(
      '6. ObligationsCalendar dynamically reflects staff hiring/firing and loan payments',
      () {
        final sim = Simulation.fromPreset();
        const applier = DecisionApplier();

        // Базовый аванс 20-го числа при 4 пекарях, 2 продавцах, 1 технологе, 1 уборщике (ФОТ 11 400 Br * 0.4 = 4 560 Br)
        final obligationsBefore =
            ObligationsCalendar.getScheduledObligationsForDate(
              sim.enterprise,
              const SimDate(2026, 1, 20),
            );
        final advanceBefore = obligationsBefore.firstWhere(
          (o) => o.type == ObligationType.payrollAdvance,
        );
        expect(
          advanceBefore.originalAmount,
          equals(const Money(456000)),
        ); // 4 560 Br

        // Добавляем пекаря напрямую в enterprise.employees
        sim.enterprise.employees.add(
          EmployeeState(
            id: 'extra_baker',
            position: 'Пекарь',
            monthlySalary: const Money(150000), // 1 500 Br
            schedule: '2/2',
            departmentAccountCode: '20',
          ),
        );

        // Новый ФОТ 12 900 Br * 0.4 = 5 160 Br
        final obligationsAfter =
            ObligationsCalendar.getScheduledObligationsForDate(
              sim.enterprise,
              const SimDate(2026, 1, 20),
            );
        final advanceAfter = obligationsAfter.firstWhere(
          (o) => o.type == ObligationType.payrollAdvance,
        );
        expect(
          advanceAfter.originalAmount,
          equals(const Money(516000)),
        ); // 5 160 Br

        // Проверяем аннуитет по кредиту: после досрочного погашения график уменьшается
        applier.apply(
          sim.enterprise,
          const RepayLoanEarly(
            date: SimDate(2026, 1, 3),
            amount: Money(1000000),
          ),
        );
        final obligations5th =
            ObligationsCalendar.getScheduledObligationsForDate(
              sim.enterprise,
              const SimDate(2026, 1, 5),
            );
        final loanOb = obligations5th.firstWhere(
          (o) => o.type == ObligationType.loanAnnuity,
        );
        expect(
          loanOb.originalAmount,
          equals(const Money(68355)),
        ); // 683.55 Br вместо 1 025.33 Br
      },
    );
  });
}

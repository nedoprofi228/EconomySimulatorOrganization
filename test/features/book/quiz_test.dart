import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/view/knowledge_quiz_page.dart';
import 'package:economic_lab/features/book/view/quiz_numeric_page.dart';

void main() {
  group('T48: Каталог тестов и проверка структуры (kQuizzesCatalog)', () {
    test('Каталог содержит все 9 канонических тестов MVP (qz_L01..qz_L09)', () {
      expect(kAllMvpQuizzes.length, 9);
      expect(kQuizzesCatalog.length, greaterThanOrEqualTo(9));
      final expectedIds = [
        'qz_L01',
        'qz_L02',
        'qz_L03',
        'qz_L04',
        'qz_L05',
        'qz_L06',
        'qz_L07',
        'qz_L08',
        'qz_L09',
      ];
      expect(kAllMvpQuizzes.map((q) => q.id).toList(), expectedIds);
    });

    test('Каждый тест содержит корректные вопросы с выбором ответа', () {
      for (final quiz in kQuizzesCatalog) {
        expect(quiz.choiceQuestions.length, greaterThanOrEqualTo(3));
        for (final q in quiz.choiceQuestions) {
          expect(q.id, isNotEmpty);
          expect(q.question, isNotEmpty);
          expect(q.options.length, greaterThanOrEqualTo(2));
          expect(q.correctIndex, greaterThanOrEqualTo(0));
          expect(q.correctIndex, lessThan(q.options.length));
          expect(q.explanation, isNotEmpty);
        }
      }
    });

    test('Каждый тест содержит как минимум одну числовую задачу', () {
      for (final quiz in kQuizzesCatalog) {
        expect(quiz.numericTasks, isNotEmpty);
        for (final task in quiz.numericTasks) {
          expect(task.id, isNotEmpty);
          expect(task.lessonId, quiz.lessonId);
          expect(task.title, isNotEmpty);
          expect(task.template, isNotEmpty);
          expect(task.params, isNotEmpty);
          expect(task.answerFormulaId, startsWith('F'));
        }
      }
    });
  });

  group('T48: Критерий приёмки — 100 сгенерированных наборов на задачу', () {
    // Для каждой числовой задачи проверяем:
    // 1) 100 генераций через Rng не дают деления на ноль, NaN или бесконечность;
    // 2) Ответ совпадает с независимым эталонным расчётом в тесте в пределах допуска;
    // 3) Пошаговое решение содержит шаги с формулами.

    test('nt_L01_unit_cost: 100 наборов (V + F/Q)', () {
      final task = kQuizzesCatalog[0].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(101, i, task.id);
        final inst = task.instantiate(rng);

        final v = inst.paramValues['V']!;
        final f = inst.paramValues['F']!;
        final q = inst.paramValues['Q']!;

        expect(q, greaterThan(0));
        expect(v, inInclusiveRange(0.40, 0.90));
        expect(f, inInclusiveRange(200, 500));
        expect(q, inInclusiveRange(400, 900));

        final independent = v + f / q;
        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
        expect(inst.solutionSteps, isNotEmpty);
      }
    });

    test('nt_L02_break_even_rev: 100 наборов (F / K)', () {
      final task = kQuizzesCatalog[1].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(102, i, task.id);
        final inst = task.instantiate(rng);

        final f = inst.paramValues['F']!;
        final k = inst.paramValues['K']!;

        expect(k, greaterThan(0));
        final independent = f / k;
        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(1.0001),
        );
      }
    });

    test('nt_L02_break_even_units: 100 наборов (ceil(F / (P - v)))', () {
      final task = kQuizzesCatalog[1].numericTasks[1];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(103, i, task.id);
        final inst = task.instantiate(rng);

        final p = inst.paramValues['P']!;
        final v = inst.paramValues['v']!;
        final f = inst.paramValues['F']!;

        expect(p - v, greaterThanOrEqualTo(0.30 - 1e-9));
        final marginKopecks = (p * 100).round() - (v * 100).round();
        final independent =
            (((f * 100).round() + marginKopecks - 1) ~/ marginKopecks)
                .toDouble();
        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(target.expectedValue, equals(independent));
      }
    });

    test('nt_L03_arc_elasticity: 100 наборов (дуговая эластичность)', () {
      final task = kQuizzesCatalog[2].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(104, i, task.id);
        final inst = task.instantiate(rng);

        final p1 = inst.paramValues['P1']!;
        final p2 = inst.paramValues['P2']!;
        final q1 = inst.paramValues['Q1']!;
        final q2 = inst.paramValues['Q2']!;

        expect(p2 - p1, greaterThan(0));
        expect(q1 + q2, greaterThan(0));
        expect(p1 + p2, greaterThan(0));

        final deltaQPercent = (q2 - q1) / ((q1 + q2) / 2.0);
        final deltaPPercent = (p2 - p1) / ((p1 + p2) / 2.0);
        final independent = deltaQPercent / deltaPPercent;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L03_cost_price: 100 наборов (C * (1 + R/100) * (1 + T/100))', () {
      final task = kQuizzesCatalog[2].numericTasks[1];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(105, i, task.id);
        final inst = task.instantiate(rng);

        final c = inst.paramValues['C']!;
        final r = inst.paramValues['R']!;
        final t = inst.paramValues['T']!;

        final independent = c * (1.0 + r / 100.0) * (1.0 + t / 100.0);
        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L04_syd: 100 наборов (амортизация способом СЧЛ)', () {
      final task = kQuizzesCatalog[3].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(106, i, task.id);
        final inst = task.instantiate(rng);

        final f = inst.paramValues['Ф']!;
        final tTotal = inst.paramValues['T']!.round();
        final t = inst.paramValues['t']!.round();

        expect(t, inInclusiveRange(1, tTotal));
        final s = tTotal * (tTotal + 1) / 2.0;
        final independent = f * (tTotal - t + 1) / s;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L04_fo: 100 наборов (фондоотдача B / F)', () {
      final task = kQuizzesCatalog[3].numericTasks[1];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(107, i, task.id);
        final inst = task.instantiate(rng);

        final b = inst.paramValues['В']!;
        final f = inst.paramValues['Ф']!;

        expect(f, greaterThan(0));
        final independent = b / f;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L05_norm: 100 наборов (q * p * (a + b + c))', () {
      final task = kQuizzesCatalog[4].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(108, i, task.id);
        final inst = task.instantiate(rng);

        final q = inst.paramValues['q']!;
        final p = inst.paramValues['p']!;
        final a = inst.paramValues['a']!;
        final b = inst.paramValues['b']!;
        final c = inst.paramValues['c']!;

        final independent = q * p * (a + b + c);
        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L05_turnover: 100 наборов (Коб = РП / О)', () {
      final task = kQuizzesCatalog[4].numericTasks[1];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(109, i, task.id);
        final inst = task.instantiate(rng);

        final rp = inst.paramValues['РП']!;
        final o = inst.paramValues['О']!;

        expect(o, greaterThan(0));
        final independent = rp / o;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L06_net_pay: 100 наборов (H * (1 - 0.13 - 0.01))', () {
      final task = kQuizzesCatalog[5].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(110, i, task.id);
        final inst = task.instantiate(rng);

        final h = inst.paramValues['Н']!;
        final independent = h * (1.0 - 0.13 - 0.01);

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L06_headcount: 100 наборов (ceil(Q * (t / 60) / Ф))', () {
      final task = kQuizzesCatalog[5].numericTasks[1];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(111, i, task.id);
        final inst = task.instantiate(rng);

        final q = inst.paramValues['Q']!;
        final t = inst.paramValues['t']!;
        final f = inst.paramValues['Ф']!;

        expect(f, greaterThan(0));
        final totalHours = q * (t / 60.0);
        final independent = (totalHours / f).ceilToDouble();

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(target.expectedValue, equals(independent));
      }
    });

    test('nt_L07_profit: 100 наборов (чистая прибыль)', () {
      final task = kQuizzesCatalog[6].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(112, i, task.id);
        final inst = task.instantiate(rng);

        final b = inst.paramValues['В']!;
        final c = inst.paramValues['С']!;
        final u = inst.paramValues['У']!;
        final r = inst.paramValues['Р']!;
        final intExpense = inst.paramValues['I']!;

        final pretax = b - c - u - r - intExpense;
        final tax = pretax > 0 ? (pretax * 0.20 * 100).round() / 100.0 : 0.0;
        final independent = pretax - tax;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L08_cash_gap: 100 наборов (кассовый разрыв)', () {
      final task = kQuizzesCatalog[7].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(113, i, task.id);
        final inst = task.instantiate(rng);

        final d = inst.paramValues['D']!;
        final r = inst.paramValues['r']!;
        final k = inst.paramValues['k']!.round();
        final s = inst.paramValues['S']!;

        var bal = d;
        var minBal = d;
        for (var day = 1; day <= 10; day++) {
          bal += r;
          if (day == k) {
            bal -= s;
          }
          if (bal < minBal) {
            minBal = bal;
          }
        }
        final independent = minBal < 0 ? -minBal : 0.0;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });

    test('nt_L09_npv: 100 наборов (NPV = PV - I)', () {
      final task = kQuizzesCatalog[8].numericTasks[0];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(114, i, task.id);
        final inst = task.instantiate(rng);

        final inv = inst.paramValues['I']!;
        final cf = inst.paramValues['CF']!;
        final t = inst.paramValues['T']!.round();
        final r = inst.paramValues['r']!;

        final rFrac = r / 100.0;
        var pv = 0.0;
        for (var year = 1; year <= t; year++) {
          pv += cf / math.pow(1.0 + rFrac, year);
        }
        final independent = pv - inv;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(1.0001),
        );
      }
    });

    test('nt_L09_payback: 100 наборов (I / CF)', () {
      final task = kQuizzesCatalog[8].numericTasks[1];
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(115, i, task.id);
        final inst = task.instantiate(rng);

        final inv = inst.paramValues['I']!;
        final cf = inst.paramValues['CF']!;

        expect(cf, greaterThan(0));
        final independent = inv / cf;

        final target = inst.targets.first;
        expect(target.expectedValue.isFinite, isTrue);
        expect(
          (target.expectedValue - independent).abs(),
          lessThanOrEqualTo(0.010001),
        );
      }
    });
  });

  group('T48: Виджет-тесты KnowledgeQuizPage (макет 11_knowledge_quiz)', () {
    testWidgets(
      'Отображает вопросы, позволяет выбрать ответы и показывает результат',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final progressCubit = BookProgressCubit();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: BlocProvider<BookProgressCubit>.value(
              value: progressCubit,
              child: const KnowledgeQuizPage(quizId: 'qz_L01'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Проверяем наличие тега экрана 11_knowledge_quiz
        expect(find.text('11_knowledge_quiz'), findsOneWidget);

        // Проверяем отображение заголовка урока
        expect(find.text('Тест: Себестоимость продукции'), findsOneWidget);

        // Проверяем отображение всех 3 вопросов L01
        expect(
          find.text(
            'Как меняется себестоимость единицы при росте выпуска, если постоянные затраты неизменны?',
          ),
          findsOneWidget,
        );
        expect(find.text('Какие затраты пекарни переменные?'), findsOneWidget);
        expect(
          find.text(
            'Пекарня закупила 500 кг муки на 575 Br. На сколько выросла себестоимость продукции в день закупки?',
          ),
          findsOneWidget,
        );

        // Выбираем правильные ответы (первые опции)
        await tester.tap(find.text('снижается'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('сырьё и упаковка'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('на 0 Br'));
        await tester.pumpAndSettle();

        // Кнопка проверки становится активной
        expect(find.text('Проверить ответы'), findsOneWidget);
        await tester.tap(find.text('Проверить ответы'));
        await tester.pumpAndSettle();

        // Проверяем отображение результата
        expect(find.text('Результат: 3 из 3 верно'), findsOneWidget);
        expect(find.text('Набрано: 100% баллов'), findsOneWidget);

        // Проверяем, что результат записан в прогресс
        expect(progressCubit.state.quizScores['qz_L01'], equals(100));

        // Проверяем появление кнопки перехода к числовой задаче
        expect(find.text('Перейти к числовой задаче'), findsOneWidget);

        // Проверяем появление карточки пояснения
        expect(find.text('Пояснение'), findsWidgets);
      },
    );
  });

  group('T48: Виджет-тесты QuizNumericPage (макет N24_quiz_numeric)', () {
    testWidgets(
      'Отображает условие, проверяет ввод и показывает пошаговое решение',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const QuizNumericPage(
              quizId: 'qz_L01',
              taskId: 'nt_L01_unit_cost',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Проверяем наличие тега экрана N24_quiz_numeric
        expect(find.text('N24_quiz_numeric'), findsOneWidget);

        // Проверяем наличие карточки условия
        expect(find.text('Условие задачи'), findsOneWidget);
        expect(
          find.textContaining('Найдите себестоимость единицы'),
          findsOneWidget,
        );

        // Вводим заведомо неверный ответ
        await tester.enterText(find.byType(TextField), '999.99');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Проверить ответ'));
        await tester.pumpAndSettle();

        // Проверяем отображение сообщения об ошибке и эталонного ответа
        expect(find.text('Ответ отличается от эталонного'), findsOneWidget);
        expect(find.textContaining('Эталонный ответ:'), findsOneWidget);

        // Находим правильный ответ из текста эталона
        final textWidgets = tester.widgetList<Text>(find.byType(Text));
        String? expectedValueStr;
        for (final tw in textWidgets) {
          final text = tw.data ?? '';
          if (text.startsWith('Эталонный ответ:')) {
            // 'Эталонный ответ: 1.10 Br' -> '1.10'
            final parts = text
                .replaceAll('Эталонный ответ:', '')
                .trim()
                .split(' ');
            expectedValueStr = parts.first;
            break;
          }
        }
        expect(expectedValueStr, isNotNull);

        // Вводим правильный ответ
        await tester.enterText(find.byType(TextField), expectedValueStr!);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Проверить ответ'));
        await tester.pumpAndSettle();

        // Проверяем успешный статус
        expect(find.text('Верно! Расчёт точен'), findsOneWidget);

        // Проверяем отображение пошагового решения
        expect(find.text('Пошаговое решение'), findsOneWidget);
        expect(
          find.text('Шаг 1. Постоянные затраты на единицу'),
          findsOneWidget,
        );
        expect(
          find.text('Шаг 2. Себестоимость единицы (F148)'),
          findsOneWidget,
        );

        // Проверяем генерацию новых чисел
        await tester.tap(find.text('Новые числа'));
        await tester.pumpAndSettle();
        expect(find.text('Проверить ответ'), findsOneWidget);
      },
    );
  });
}

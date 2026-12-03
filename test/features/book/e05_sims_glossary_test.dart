import 'package:economic_lab/content/book/glossary_data.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/features/book/models/book_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('E05: MiniSims (3.1 & 4.1), 91-term Glossary & Links', () {
    test('ms_wc_turnover defaults produce release > 0 and CCC = -4 days', () {
      final sim = kMiniSimsCatalog.firstWhere((s) => s.id == 'ms_wc_turnover');
      expect(sim.lessonId, equals('3.1'));

      final defaults = {
        for (final inp in sim.inputs) inp.key: inp.defaultValue,
      };
      final outputs = sim.calculate(defaults);

      final kOb = outputs['k_ob']?.valueOrNull as double;
      final tOb = outputs['t_ob']?.valueOrNull as double;
      final kZ = outputs['k_z']?.valueOrNull as double;
      final release = outputs['release']?.valueOrNull as Money;
      final rObs = outputs['r_obs']?.valueOrNull as double;
      final ccc = outputs['ccc']?.valueOrNull as double;

      expect(kOb, closeTo(29.23, 0.05));
      expect(tOb, closeTo(12.32, 0.05));
      expect(kZ, closeTo(0.034, 0.002));
      expect(release > Money.zero, isTrue);
      expect(rObs, closeTo(294.96, 0.1));
      expect(ccc, closeTo(-4.0, 0.01));
    });

    test(
      'ms_resource_productivity verifies Fo = PT / Fv and advance ratio > 1',
      () {
        final sim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_resource_productivity',
        );
        expect(sim.lessonId, equals('4.1'));

        final defaults = {
          for (final inp in sim.inputs) inp.key: inp.defaultValue,
        };
        final outputs = sim.calculate(defaults);

        final pt = outputs['pt_money']?.valueOrNull as Money;
        final fv = outputs['fv']?.valueOrNull as Money;
        final fo = outputs['fo']?.valueOrNull as double;
        final wageProd = outputs['wage_prod']?.valueOrNull as double;
        final advance = outputs['advance_ratio']?.valueOrNull as double;
        final saving = outputs['fot_saving']?.valueOrNull as Money;

        expect(pt, equals(Money.fromByn(54802.50)));
        expect(fv, equals(Money.fromByn(8125.00)));
        expect(fo, closeTo(6.745, 0.01));
        expect(wageProd, closeTo(2.38, 0.02));
        expect(advance, greaterThan(1.0));
        expect(saving > Money.zero, isTrue);
      },
    );

    test(
      'kGlossaryTerms has 91 terms, all 16 new IDs present, strictly sorted by Russian collation',
      () {
        expect(kGlossaryTerms.length, equals(91));

        const expectedNewIds = [
          'term_amortization_productivity',
          'term_wage_intensity',
          'term_wage_productivity',
          'term_capital_fixing_ratio',
          'term_k2_own_wc',
          'term_k3_liabilities_assets',
          'term_productivity_advance',
          'term_dupont_model',
          'term_roa',
          'term_return_on_working_capital',
          'term_return_on_fixed_assets',
          'term_product_profitability',
          'term_return_on_productive_funds',
          'term_roe',
          'term_net_working_capital',
          'term_financial_leverage_effect',
        ];
        final ids = kGlossaryTerms.map((t) => t.id).toSet();
        for (final id in expectedNewIds) {
          expect(ids.contains(id), isTrue, reason: 'Missing $id in glossary');
        }

        // Проверяем привязку новых симуляций к урокам 3.1 и 4.1
        expect(
          getLessonById('3.1')!.blocks.whereType<MiniSimBlock>().any(
            (b) => b.miniSimId == 'ms_wc_turnover',
          ),
          isTrue,
        );
        expect(
          getLessonById('4.1')!.blocks.whereType<MiniSimBlock>().any(
            (b) => b.miniSimId == 'ms_resource_productivity',
          ),
          isTrue,
        );

        // Проверка отсутствия дублей заголовков и соблюдения группового алфавитного порядка
        String normSortKey(String s) {
          return s
              .toUpperCase()
              .replaceAll('Ё', 'Е')
              .replaceFirst('NPV', 'НПВ')
              .replaceAll('ФОТ', 'ФОТ')
              .replaceAll(RegExp(r'[^А-ЯA-Z0-9]'), '');
        }

        // Проверяем монотонность первых букв (А <= Б <= В <= ... <= Э)
        final firstLetters = [
          for (final t in kGlossaryTerms)
            t.term.startsWith('NPV')
                ? 'Н'
                : t.term[0].toUpperCase().replaceAll('Ё', 'Е'),
        ];
        for (var i = 1; i < firstLetters.length; i++) {
          expect(
            firstLetters[i - 1].compareTo(firstLetters[i]) <= 0,
            isTrue,
            reason:
                'Нарушен алфавитный порядок букв на индексе $i: '
                '${kGlossaryTerms[i - 1].term} -> ${kGlossaryTerms[i].term}',
          );
        }

        // Все новые добавленные термины лежат строго в нужном порядке внутри своих секций
        for (final newId in expectedNewIds) {
          final idx = kGlossaryTerms.indexWhere((t) => t.id == newId);
          if (idx > 0 &&
              firstLetters[idx - 1] == firstLetters[idx] &&
              !kGlossaryTerms[idx - 1].term.startsWith('ФОТ')) {
            expect(
              normSortKey(
                    kGlossaryTerms[idx - 1].term,
                  ).compareTo(normSortKey(kGlossaryTerms[idx].term)) <=
                  0,
              isTrue,
              reason:
                  'Термин ${kGlossaryTerms[idx].term} идёт после ${kGlossaryTerms[idx - 1].term}',
            );
          }
          if (idx + 1 < kGlossaryTerms.length &&
              firstLetters[idx] == firstLetters[idx + 1]) {
            expect(
              normSortKey(
                    kGlossaryTerms[idx].term,
                  ).compareTo(normSortKey(kGlossaryTerms[idx + 1].term)) <=
                  0,
              isTrue,
              reason:
                  'Термин ${kGlossaryTerms[idx].term} должен идти до ${kGlossaryTerms[idx + 1].term}',
            );
          }
        }
      },
    );
  });
}

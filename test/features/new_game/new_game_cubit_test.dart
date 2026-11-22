import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/features/new_game/cubit/new_game_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NewGameCubit Tests (T32)', () {
    late NewGameCubit cubit;

    setUp(() {
      cubit = NewGameCubit();
    });

    tearDown(() {
      cubit.close();
    });

    test('Initial state contains correct default values', () {
      final state = cubit.state;
      expect(state.selectedBusinessId, 'bakery');
      expect(state.isBakery, isTrue);
      expect(state.categoryFilter, 'all');
      expect(state.seed, 20260101);
      expect(state.retailPrices['baton'], const Money(210));
      expect(state.retailPrices['bun'], const Money(160));
      expect(state.retailPrices['croissant'], const Money(350));
      expect(state.initialCapital, const Money(5500000));
      expect(state.loanAmount, const Money(3000000));
      expect(state.employeeCount, 8);
    });

    test('selectBusiness and setCategory emit updated state', () {
      cubit.selectBusiness('furniture');
      expect(cubit.state.selectedBusinessId, 'furniture');
      expect(cubit.state.isBakery, isFalse);

      cubit.setCategory('production');
      expect(cubit.state.categoryFilter, 'production');
    });

    test('setSeed and updatePrice modify configuration', () {
      cubit.setSeed(999999);
      expect(cubit.state.seed, 999999);

      cubit.updatePrice('baton', const Money(250));
      expect(cubit.state.retailPrices['baton'], const Money(250));
      // other prices remain intact
      expect(cubit.state.retailPrices['croissant'], const Money(350));
    });

    test('resetToDefaults resets seed and retail prices', () {
      cubit.setSeed(12345);
      cubit.updatePrice('baton', const Money(300));
      expect(cubit.state.seed, 12345);
      expect(cubit.state.retailPrices['baton'], const Money(300));

      cubit.resetToDefaults();
      expect(cubit.state.seed, 20260101);
      expect(cubit.state.retailPrices['baton'], const Money(210));
      expect(cubit.state.selectedBusinessId, 'bakery');
    });

    test('buildPreset constructs BakeryPreset with updated retail prices', () {
      cubit.updatePrice('baton', const Money(230));
      cubit.updatePrice('croissant', const Money(400));

      final preset = cubit.buildPreset();
      expect(preset.enterpriseName, 'ООО «Пекарня „Успех“»');

      final baton = preset.products.firstWhere((p) => p.id == 'baton');
      expect(baton.retailPriceWithVat, const Money(230));

      final poppy = preset.products.firstWhere((p) => p.id == 'bun');
      expect(poppy.retailPriceWithVat, const Money(160));

      final croissant = preset.products.firstWhere((p) => p.id == 'croissant');
      expect(croissant.retailPriceWithVat, const Money(400));
    });
  });
}

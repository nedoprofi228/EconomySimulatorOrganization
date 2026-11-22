import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/features/new_game/cubit/new_game_cubit.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NewGame Pages Tests (T32)', () {
    late SimulationBloc simBloc;
    late NewGameCubit newGameCubit;

    setUp(() {
      simBloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
      );
      newGameCubit = NewGameCubit();
    });

    tearDown(() async {
      await simBloc.close();
      await newGameCubit.close();
    });

    testWidgets(
      'ChooseBusinessPage displays businesses and navigates to setup',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = createAppRouter(
          initialLocation: AppRoutePaths.chooseBusiness,
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<SimulationBloc>.value(value: simBloc),
              BlocProvider<NewGameCubit>.value(value: newGameCubit),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Выбор предприятия'), findsWidgets);
        expect(find.text('Пекарня «Успех»'), findsOneWidget);
        expect(find.text('Мебельная фабрика'), findsOneWidget);
        expect(find.text('Швейное предприятие'), findsOneWidget);
        expect(find.text('Как выбрать'), findsOneWidget);
        expect(
          find.byKey(const Key('choose_business_continue_button')),
          findsOneWidget,
        );

        // Tap "К стартовым параметрам" -> navigates to /simulator/setup
        await tester.tap(
          find.byKey(const Key('choose_business_continue_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Стартовые параметры'), findsWidgets);
        expect(find.text('Розничные цены'), findsOneWidget);
      },
    );

    testWidgets('GameSetupPage adjusts prices, resets, and starts simulation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final router = createAppRouter(initialLocation: AppRoutePaths.gameSetup);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SimulationBloc>.value(value: simBloc),
            BlocProvider<NewGameCubit>.value(value: newGameCubit),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Стартовые параметры'), findsWidgets);
      expect(find.text('Дата старта'), findsOneWidget);
      expect(find.text('1 января 2026'), findsOneWidget);
      expect(find.text('Стартовый капитал'), findsOneWidget);
      expect(find.textContaining('55'), findsWidgets);
      expect(find.text('Кредит'), findsOneWidget);
      expect(find.textContaining('30'), findsWidgets);
      expect(find.text('Батон'), findsOneWidget);
      expect(find.text('Булочка с маком'), findsOneWidget);
      expect(find.text('Круассан'), findsOneWidget);
      expect(find.text('8 сотрудников'), findsOneWidget);
      expect(find.text('20260101'), findsOneWidget);

      // Tap plus icon on baton price stepper -> becomes 2,20 Br
      final plusButtons = find.byIcon(Icons.add_circle_outline);
      expect(plusButtons, findsNWidgets(3));
      await tester.tap(plusButtons.first);
      await tester.pumpAndSettle();

      // Baton should now be 2,20 Br
      expect(find.textContaining('2,20'), findsOneWidget);

      // Tap "По умолчанию" -> resets back to 2,10 Br
      await tester.tap(find.byKey(const Key('game_setup_reset_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('2,10'), findsOneWidget);

      // Increase baton price again to 2,20 Br before starting
      await tester.tap(plusButtons.first);
      await tester.pumpAndSettle();
      expect(find.textContaining('2,20'), findsOneWidget);

      // Tap "Начать симуляцию" -> dispatches GameStarted with custom preset and navigates to /simulator
      await tester.tap(find.byKey(const Key('game_setup_start_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Simulation should now be active with the customized baton price of 2,20 Br
      expect(simBloc.state.status, isNot(equals(SimulationStatus.idle)));
      final batonProduct = simBloc.simulation?.enterprise.preset.products
          .firstWhere((p) => p.id == 'baton');
      expect(batonProduct?.retailPriceWithVat, const Money(220));
      expect(find.text('Панель предприятия'), findsOneWidget);
    });
  });
}

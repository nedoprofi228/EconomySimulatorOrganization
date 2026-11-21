import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/book/view/book_page.dart';
import '../features/debug/view/debug_widgets_page.dart';
import '../features/home/view/home_page.dart';
import '../features/reports/view/analytics_page.dart';
import '../features/settings/view/more_page.dart';
import '../features/simulation/view/simulation_page.dart';
import 'scaffold.dart';
import 'stub_screen.dart';

/// Centralized route paths for all screens from docs/SCREENS.md.
abstract final class AppRoutePaths {
  // Shell Tab roots
  static const String home = '/home';
  static const String simulator = '/simulator';
  static const String book = '/book';
  static const String analytics = '/analytics';
  static const String more = '/more';

  // Home branch
  static const String firstLaunch = '/home/first-launch';

  // Simulator branch
  static const String chooseBusiness = '/simulator/choose-business';
  static const String gameSetup = '/simulator/setup';
  static const String crisisDashboard = '/simulator/crisis-dashboard';
  static const String paymentCalendar = '/simulator/payments';
  static const String decisionResult = '/simulator/decision-result';
  static const String management = '/simulator/management';
  static const String managementPrices = '/simulator/management/prices';
  static const String managementPurchases = '/simulator/management/purchases';
  static const String orderSheet = '/simulator/management/order';
  static const String staff = '/simulator/management/staff';
  static const String hireSheet = '/simulator/management/hire';
  static const String equipment = '/simulator/management/equipment';
  static const String equipmentService =
      '/simulator/management/equipment-service';
  static const String financeLoans = '/simulator/management/finance';
  static const String loanSheet = '/simulator/management/loan';

  // Book branch
  static const String bookLesson = '/book/lesson';
  static const String bookLessonTheory = '/book/lesson/theory';
  static const String bookLessonSimulation = '/book/lesson/simulation';
  static const String bookLessonBreakdown = '/book/lesson/breakdown';
  static const String bookLessonSummary = '/book/lesson/summary';
  static const String bookQuiz = '/book/quiz';
  static const String bookQuizNumeric = '/book/quiz/numeric';
  static const String bookDictionary = '/book/dictionary';

  // Analytics branch
  static const String reports = '/analytics/reports';
  static const String reportPnl = '/analytics/reports/pnl';
  static const String reportMargin = '/analytics/reports/margin';
  static const String reportCashFlow = '/analytics/reports/cashflow';
  static const String reportBalance = '/analytics/reports/balance';
  static const String payrollTaxes = '/analytics/reports/payroll-taxes';
  static const String decisionHistory = '/analytics/history';
  static const String decisionHistoryDetail = '/analytics/history/detail';
  static const String scenarioAnalysis = '/analytics/scenarios';

  // More branch
  static const String settings = '/more/settings';
  static const String saves = '/more/saves';
  static const String about = '/more/about';

  // Root overlays (without bottom navigation bar)
  static const String notifications = '/notifications';
  static const String economicEvent = '/event';
  static const String anticrisisMeasures = '/crisis/measures';
  static const String financialCollapse = '/crisis/collapse';
  static const String replayFromMonth = '/crisis/replay';

  // Debug & Developer tools
  static const String debugWidgets = '/debug/widgets';

  /// Complete list of all screen paths for programmatic verification.
  static const List<String> allScreenPaths = [
    home,
    firstLaunch,
    simulator,
    chooseBusiness,
    gameSetup,
    crisisDashboard,
    paymentCalendar,
    decisionResult,
    management,
    managementPrices,
    managementPurchases,
    orderSheet,
    staff,
    hireSheet,
    equipment,
    equipmentService,
    financeLoans,
    loanSheet,
    book,
    bookLesson,
    bookLessonTheory,
    bookLessonSimulation,
    bookLessonBreakdown,
    bookLessonSummary,
    bookQuiz,
    bookQuizNumeric,
    bookDictionary,
    analytics,
    reports,
    reportPnl,
    reportMargin,
    reportCashFlow,
    reportBalance,
    payrollTaxes,
    decisionHistory,
    decisionHistoryDetail,
    scenarioAnalysis,
    more,
    settings,
    saves,
    about,
    notifications,
    economicEvent,
    anticrisisMeasures,
    financialCollapse,
    replayFromMonth,
    debugWidgets,
  ];
}

/// Builds a GoRouter instance for the EconomicLab application.
GoRouter createAppRouter({
  String initialLocation = AppRoutePaths.home,
  List<NavigatorObserver>? observers,
  GlobalKey<NavigatorState>? rootNavigatorKey,
}) {
  final rootKey =
      rootNavigatorKey ?? GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    observers: observers,
    errorBuilder: (context, state) => StubScreen(
      title: 'Страница не найдена',
      subtitle: 'Маршрут ${state.uri} не существует',
      screenId: '404_not_found',
      isOverlay: true,
    ),
    routes: [
      // Top-level redirects for convenience
      GoRoute(path: '/', redirect: (context, state) => AppRoutePaths.home),
      GoRoute(
        path: '/settings',
        redirect: (context, state) => AppRoutePaths.settings,
      ),
      GoRoute(
        path: '/saves',
        redirect: (context, state) => AppRoutePaths.saves,
      ),
      GoRoute(
        path: '/new-game',
        redirect: (context, state) => AppRoutePaths.chooseBusiness,
      ),
      GoRoute(
        path: '/first-launch',
        redirect: (context, state) => AppRoutePaths.firstLaunch,
      ),
      GoRoute(
        path: '/crisis',
        redirect: (context, state) => AppRoutePaths.financialCollapse,
      ),
      GoRoute(
        path: '/event/result',
        redirect: (context, state) => AppRoutePaths.decisionResult,
      ),

      // Root overlays (fullscreenDialog / without bottom bar)
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.notifications,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const StubScreen(
            title: 'Уведомления',
            subtitle: 'История операционных уведомлений и оповещений',
            screenId: 'N13_notifications',
            isOverlay: true,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.economicEvent,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const StubScreen(
            title: 'Экономическое событие',
            subtitle: 'Внеплановое событие, требующее управленческого решения',
            screenId: '04_economic_event',
            isOverlay: true,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.anticrisisMeasures,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const StubScreen(
            title: 'Антикризисные меры',
            subtitle: 'Выбор пакета экстренных мер для спасения предприятия',
            screenId: 'N16_anticrisis_measures',
            isOverlay: true,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.financialCollapse,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const StubScreen(
            title: 'Критическая неплатёжеспособность',
            subtitle: 'Финансовый крах и анализ причин несостоятельности',
            screenId: 'N10_financial_collapse',
            isOverlay: true,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.replayFromMonth,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const StubScreen(
            title: 'Повторить с месяца',
            subtitle: 'Возврат к контрольной точке симуляции',
            screenId: 'N22_replay_from_month',
            isOverlay: true,
          ),
        ),
      ),

      // StatefulShellRoute for 5 tabs
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppScaffold(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Главная
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.home,
                builder: (context, state) => const HomePage(),
                routes: [
                  GoRoute(
                    path: 'first-launch',
                    builder: (context, state) => const StubScreen(
                      title: 'Первый запуск',
                      subtitle: 'Главная до запуска симуляции',
                      screenId: 'N25_first_launch',
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Branch 1: Симулятор
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.simulator,
                builder: (context, state) => const SimulationPage(),
                routes: [
                  GoRoute(
                    path: 'choose-business',
                    builder: (context, state) => const StubScreen(
                      title: 'Выбор предприятия',
                      subtitle: 'Выбор типа предприятия и сценария',
                      screenId: '02_choose_business',
                    ),
                  ),
                  GoRoute(
                    path: 'setup',
                    builder: (context, state) => const StubScreen(
                      title: 'Стартовые параметры',
                      subtitle: 'Настройка начальных параметров бизнеса',
                      screenId: 'N01_game_setup',
                    ),
                  ),
                  GoRoute(
                    path: 'crisis-dashboard',
                    builder: (context, state) => const StubScreen(
                      title: 'Панель в кризисе',
                      subtitle: 'Панель предприятия в состоянии кризиса',
                      screenId: 'N14_business_dashboard_crisis',
                    ),
                  ),
                  GoRoute(
                    path: 'payments',
                    builder: (context, state) => const StubScreen(
                      title: 'Календарь платежей',
                      subtitle: 'График платежей, налогов и обязательств',
                      screenId: 'N04_payment_calendar',
                    ),
                  ),
                  GoRoute(
                    path: 'decision-result',
                    builder: (context, state) => const StubScreen(
                      title: 'Результат решения',
                      subtitle: 'Оценка влияния принятого решения',
                      screenId: '05_decision_result',
                    ),
                  ),
                  GoRoute(
                    path: 'management',
                    builder: (context, state) => const StubScreen(
                      title: 'Управление предприятием',
                      subtitle: 'Производство, цены, закупки, персонал',
                      screenId: '06_business_management',
                    ),
                    routes: [
                      GoRoute(
                        path: 'prices',
                        builder: (context, state) => const StubScreen(
                          title: 'Управление ценами',
                          subtitle: 'Цены на продукцию, спрос и эластичность',
                          screenId: 'N15_management_prices',
                        ),
                      ),
                      GoRoute(
                        path: 'purchases',
                        builder: (context, state) => const StubScreen(
                          title: 'Склад и закупки',
                          subtitle: 'Остатки сырья и оформление поставок',
                          screenId: 'N05_inventory_purchases',
                        ),
                      ),
                      GoRoute(
                        path: 'order',
                        builder: (context, state) => const StubScreen(
                          title: 'Новый заказ',
                          subtitle: 'Оформление заказа сырья (bottom sheet)',
                          screenId: 'N21_order_sheet',
                        ),
                      ),
                      GoRoute(
                        path: 'staff',
                        builder: (context, state) => const StubScreen(
                          title: 'Персонал',
                          subtitle:
                              'Штат сотрудников, смены и фонд оплаты труда',
                          screenId: 'N06_staff',
                        ),
                      ),
                      GoRoute(
                        path: 'hire',
                        builder: (context, state) => const StubScreen(
                          title: 'Нанять сотрудника',
                          subtitle:
                              'Условия найма и расчёт затрат (bottom sheet)',
                          screenId: 'N20_hire_sheet',
                        ),
                      ),
                      GoRoute(
                        path: 'equipment',
                        builder: (context, state) => const StubScreen(
                          title: 'Оборудование',
                          subtitle: 'Состояние оборудования и амортизация',
                          screenId: 'N07_equipment',
                        ),
                      ),
                      GoRoute(
                        path: 'equipment-service',
                        builder: (context, state) => const StubScreen(
                          title: 'Обслуживание оборудования',
                          subtitle: 'Ремонт, ТО и модернизация (bottom sheet)',
                          screenId: 'equipment_service',
                        ),
                      ),
                      GoRoute(
                        path: 'finance',
                        builder: (context, state) => const StubScreen(
                          title: 'Финансы и кредиты',
                          subtitle:
                              'Кредитные обязательства и расчёт аннуитета',
                          screenId: 'N08_finance_loans',
                        ),
                      ),
                      GoRoute(
                        path: 'loan',
                        builder: (context, state) => const StubScreen(
                          title: 'Взять кредит',
                          subtitle:
                              'Оформление кредита и график выплат (bottom sheet)',
                          screenId: 'take_loan',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Branch 2: Книга
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.book,
                builder: (context, state) => const BookPage(),
                routes: [
                  GoRoute(
                    path: 'lesson',
                    builder: (context, state) => const StubScreen(
                      title: 'Себестоимость продукции',
                      subtitle: 'Теоретический материал урока',
                      screenId: '08_lesson_theory',
                    ),
                    routes: [
                      GoRoute(
                        path: 'theory',
                        builder: (context, state) => const StubScreen(
                          title: 'Урок: теория',
                          subtitle: 'Теоретический материал урока',
                          screenId: '08_lesson_theory',
                        ),
                      ),
                      GoRoute(
                        path: 'simulation',
                        builder: (context, state) => const StubScreen(
                          title: 'Мини-симуляция',
                          subtitle: 'Интерактивная модель расчёта формул',
                          screenId: '09_lesson_simulation',
                        ),
                      ),
                      GoRoute(
                        path: 'breakdown',
                        builder: (context, state) => const StubScreen(
                          title: 'Разбор по шагам',
                          subtitle: 'Пошаговый расчёт себестоимости',
                          screenId: 'N23_lesson_breakdown',
                        ),
                      ),
                      GoRoute(
                        path: 'summary',
                        builder: (context, state) => const StubScreen(
                          title: 'Вывод по уроку',
                          subtitle: 'Ключевые выводы и закрепление материала',
                          screenId: 'lesson_summary',
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'quiz',
                    builder: (context, state) => const StubScreen(
                      title: 'Проверка знаний',
                      subtitle: 'Тест с выбором ответа',
                      screenId: '11_knowledge_quiz',
                    ),
                    routes: [
                      GoRoute(
                        path: 'numeric',
                        builder: (context, state) => const StubScreen(
                          title: 'Числовая задача',
                          subtitle:
                              'Экономическая задача с расчётом показателя',
                          screenId: 'N24_quiz_numeric',
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'dictionary',
                    builder: (context, state) => const StubScreen(
                      title: 'Экономический словарь',
                      subtitle: 'Глоссарий терминов и понятий',
                      screenId: '12_economic_dictionary',
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Branch 3: Аналитика
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.analytics,
                builder: (context, state) => const AnalyticsPage(),
                routes: [
                  GoRoute(
                    path: 'reports',
                    builder: (context, state) => const StubScreen(
                      title: 'Отчёты: Прибыли и убытки',
                      subtitle: 'Отчёт о прибылях и убытках (ОПиУ)',
                      screenId: 'N02_reports',
                    ),
                    routes: [
                      GoRoute(
                        path: 'pnl',
                        builder: (context, state) => const StubScreen(
                          title: 'Отчёты: Прибыли и убытки',
                          subtitle: 'Отчёт о прибылях и убытках (ОПиУ)',
                          screenId: 'N02_reports',
                        ),
                      ),
                      GoRoute(
                        path: 'margin',
                        builder: (context, state) => const StubScreen(
                          title: 'Маржинальный отчёт',
                          subtitle: 'CVP-анализ и точка безубыточности',
                          screenId: 'N19_report_margin',
                        ),
                      ),
                      GoRoute(
                        path: 'cashflow',
                        builder: (context, state) => const StubScreen(
                          title: 'Движение денег',
                          subtitle: 'Отчёт о движении денежных средств (ДДС)',
                          screenId: 'N18_report_cashflow',
                        ),
                      ),
                      GoRoute(
                        path: 'balance',
                        builder: (context, state) => const StubScreen(
                          title: 'Бухгалтерский баланс',
                          subtitle:
                              'Активы, пассивы и коэффициенты ликвидности',
                          screenId: 'N17_report_balance',
                        ),
                      ),
                      GoRoute(
                        path: 'payroll-taxes',
                        builder: (context, state) => const StubScreen(
                          title: 'Зарплата и налоги',
                          subtitle: 'ФСЗН, подоходный налог и начисления',
                          screenId: 'N03_payroll_taxes',
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'history',
                    builder: (context, state) => const StubScreen(
                      title: 'История решений',
                      subtitle: 'Журнал управленческих решений',
                      screenId: 'N09_decision_history',
                    ),
                    routes: [
                      GoRoute(
                        path: 'detail',
                        builder: (context, state) => const StubScreen(
                          title: 'Подробности решения',
                          subtitle: 'Детальный разбор принятого решения',
                          screenId: 'decision_detail',
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'scenarios',
                    builder: (context, state) => const StubScreen(
                      title: 'Сценарный анализ',
                      subtitle: 'Моделирование сценариев «Что если?»',
                      screenId: '10_scenario_analysis',
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Branch 4: Ещё
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.more,
                builder: (context, state) => const MorePage(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const StubScreen(
                      title: 'Настройки',
                      subtitle: 'Параметры симуляции и приложения',
                      screenId: 'N11_settings',
                    ),
                  ),
                  GoRoute(
                    path: 'saves',
                    builder: (context, state) => const StubScreen(
                      title: 'Сохранения',
                      subtitle: 'Управление слотами сохранений',
                      screenId: 'N12_saves',
                    ),
                  ),
                  GoRoute(
                    path: 'about',
                    builder: (context, state) => const StubScreen(
                      title: 'О проекте',
                      subtitle: 'Учебный симулятор «Экономическая лаборатория»',
                      screenId: 'about',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // Debug & Showcase tools
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.debugWidgets,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const DebugWidgetsPage(),
        ),
      ),

      // Catch-all route for unknown paths (prevents GoRouter 17 empty matches crash on popRoute)
      GoRoute(
        parentNavigatorKey: rootKey,
        path: '/:path(.*)',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: StubScreen(
            title: 'Страница не найдена',
            subtitle: 'Маршрут ${state.uri} не существует',
            screenId: '404_not_found',
            isOverlay: true,
          ),
        ),
      ),
    ],
  );
}

/// Global shared router instance.
final GoRouter appRouter = createAppRouter();

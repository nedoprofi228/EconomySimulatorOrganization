import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/layout/breakpoints.dart';
import '../features/book/view/book_page.dart';
import '../features/book/view/economic_dictionary_page.dart';
import '../features/book/view/knowledge_quiz_page.dart';
import '../features/book/view/lesson_breakdown_page.dart';
import '../features/book/view/lesson_simulation_page.dart';
import '../features/book/view/lesson_summary_page.dart';
import '../features/book/view/lesson_theory_page.dart';
import '../features/book/view/quiz_numeric_page.dart';
import '../features/book/models/book_models.dart';
import '../content/book/lessons/lessons_catalog.dart';
import '../features/cases/view/cases_launcher_page.dart';
import '../features/debug/view/debug_widgets_page.dart';
import '../features/home/view/first_launch_page.dart';
import '../features/home/view/home_page.dart';
import '../features/management/view/management_page.dart';
import '../features/new_game/cubit/new_game_cubit.dart';
import '../features/new_game/view/choose_business_page.dart';
import '../features/new_game/view/game_setup_page.dart';
import '../features/reports/view/analytics_page.dart';
import '../features/reports/view/decision_detail_page.dart';
import '../features/reports/view/decision_history_page.dart';
import '../features/reports/view/efficiency_page.dart';
import '../features/reports/view/payment_calendar_page.dart';
import '../features/reports/view/payroll_taxes_page.dart';
import '../features/reports/view/reports_page.dart';
import '../features/scenarios/view/scenario_analysis_page.dart';
import '../features/saves/view/saves_page.dart';
import '../features/settings/view/about_page.dart';
import '../features/settings/view/more_page.dart';
import '../features/settings/view/settings_page.dart';
import '../features/simulation/view/notifications_page.dart';
import '../features/simulation/view/simulation_page.dart';
import '../engine/model/game_event.dart';
import '../features/crisis/view/anticrisis_measures_page.dart';
import '../features/crisis/view/financial_collapse_page.dart';
import '../features/crisis/view/replay_from_month_page.dart';
import '../features/events/models/event_forecast.dart';
import '../features/events/view/decision_result_page.dart';
import '../features/events/view/economic_event_page.dart';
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
  static const String cases = '/cases';

  // Home branch
  static const String firstLaunch = '/home/first-launch';

  // Simulator branch
  static const String chooseBusiness = '/simulator/choose-business';
  static const String gameSetup = '/simulator/setup';
  static const String crisisDashboard = '/simulator/crisis-dashboard';
  static const String paymentCalendar = '/simulator/payments';
  static const String decisionResult = '/decision-result';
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
  static const String efficiency = '/analytics/efficiency';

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
    efficiency,
    more,
    cases,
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
      GoRoute(
        path: '/simulator/decision-result',
        redirect: (context, state) => AppRoutePaths.decisionResult,
      ),

      // Root overlays (fullscreenDialog / without bottom bar)
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.notifications,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const NotificationsPage(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.economicEvent,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: EconomicEventPage(
            event: state.extra is GameEvent ? state.extra as GameEvent : null,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.decisionResult,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: DecisionResultPage(
            result: state.extra is EventComparisonResult
                ? state.extra as EventComparisonResult
                : null,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.anticrisisMeasures,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const AnticrisisMeasuresPage(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.financialCollapse,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const FinancialCollapsePage(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: AppRoutePaths.replayFromMonth,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const ReplayFromMonthPage(),
        ),
      ),

      // StatefulShellRoute for tabs
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppScaffold(
            navigationShell: navigationShell,
            currentPath: state.uri.path,
          );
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
                    builder: (context, state) => const FirstLaunchPage(),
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
                    builder: (context, state) => ChooseBusinessPage(
                      cubit: state.extra is NewGameCubit
                          ? state.extra as NewGameCubit
                          : null,
                    ),
                  ),
                  GoRoute(
                    path: 'setup',
                    builder: (context, state) => GameSetupPage(
                      cubit: state.extra is NewGameCubit
                          ? state.extra as NewGameCubit
                          : null,
                      initialBusinessId: state.uri.queryParameters['business'],
                    ),
                  ),
                  GoRoute(
                    path: 'crisis-dashboard',
                    builder: (context, state) => const SimulationPage(),
                  ),
                  GoRoute(
                    path: 'payments',
                    builder: (context, state) => const PaymentCalendarPage(),
                  ),
                  GoRoute(
                    path: 'management',
                    builder: (context, state) =>
                        const ManagementPage(initialTab: 0),
                    routes: [
                      GoRoute(
                        path: 'prices',
                        builder: (context, state) =>
                            const ManagementPage(initialTab: 1),
                      ),
                      GoRoute(
                        path: 'purchases',
                        builder: (context, state) =>
                            const ManagementPage(initialTab: 2),
                      ),
                      GoRoute(
                        path: 'order',
                        builder: (context, state) => const ManagementPage(
                          initialTab: 2,
                          autoOpenOrderSheet: true,
                        ),
                      ),
                      GoRoute(
                        path: 'staff',
                        builder: (context, state) =>
                            const ManagementPage(initialTab: 3),
                      ),
                      GoRoute(
                        path: 'hire',
                        builder: (context, state) => const ManagementPage(
                          initialTab: 3,
                          autoOpenHireSheet: true,
                        ),
                      ),
                      GoRoute(
                        path: 'equipment',
                        builder: (context, state) =>
                            const ManagementPage(initialTab: 4),
                      ),
                      GoRoute(
                        path: 'equipment-service',
                        builder: (context, state) => const ManagementPage(
                          initialTab: 4,
                          autoOpenRepairSheet: true,
                        ),
                      ),
                      GoRoute(
                        path: 'finance',
                        builder: (context, state) =>
                            const ManagementPage(initialTab: 5),
                      ),
                      GoRoute(
                        path: 'loan',
                        builder: (context, state) => const ManagementPage(
                          initialTab: 5,
                          autoOpenLoanSheet: true,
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
                builder: (context, state) {
                  final id =
                      state.uri.queryParameters['id'] ??
                      state.uri.queryParameters['lessonId'];
                  return BookPage(initialLessonId: id);
                },
                routes: [
                  GoRoute(
                    path: 'lesson',
                    builder: (context, state) {
                      final id =
                          state.uri.queryParameters['id'] ??
                          state.uri.queryParameters['lessonId'];
                      if (isDesktopLayout(context)) {
                        return BookPage(
                          initialLessonId: id ?? (state.extra as String?),
                        );
                      }
                      final lesson = state.extra is Lesson
                          ? state.extra as Lesson
                          : getLessonById(id ?? (state.extra as String?));
                      return LessonTheoryPage(lesson: lesson, lessonId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'theory',
                        builder: (context, state) {
                          final id =
                              state.uri.queryParameters['id'] ??
                              state.uri.queryParameters['lessonId'];
                          final lesson = state.extra is Lesson
                              ? state.extra as Lesson
                              : getLessonById(id ?? (state.extra as String?));
                          return LessonTheoryPage(lesson: lesson, lessonId: id);
                        },
                      ),
                      GoRoute(
                        path: 'simulation',
                        builder: (context, state) {
                          final id =
                              state.uri.queryParameters['id'] ??
                              state.uri.queryParameters['miniSimId'] ??
                              (state.extra as String?);
                          final fromEnterprise =
                              state.uri.queryParameters['fromEnterprise'] ==
                              'true';
                          return LessonSimulationPage(
                            miniSimId: id,
                            useEnterpriseData: fromEnterprise,
                          );
                        },
                      ),
                      GoRoute(
                        path: 'breakdown',
                        builder: (context, state) {
                          final id =
                              state.uri.queryParameters['id'] ??
                              state.uri.queryParameters['lessonId'] ??
                              (state.extra as String?);
                          return LessonBreakdownPage(lessonId: id);
                        },
                      ),
                      GoRoute(
                        path: 'summary',
                        builder: (context, state) {
                          final id =
                              state.uri.queryParameters['id'] ??
                              state.uri.queryParameters['lessonId'] ??
                              (state.extra as String?);
                          return LessonSummaryPage(lessonId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'quiz',
                    builder: (context, state) {
                      final id =
                          state.uri.queryParameters['id'] ??
                          state.uri.queryParameters['quizId'] ??
                          (state.extra as String?);
                      return KnowledgeQuizPage(quizId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'numeric',
                        builder: (context, state) {
                          final quizId = state.uri.queryParameters['quizId'];
                          final taskId =
                              state.uri.queryParameters['id'] ??
                              state.uri.queryParameters['taskId'] ??
                              (state.extra as String?);
                          return QuizNumericPage(
                            quizId: quizId,
                            taskId: taskId,
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'dictionary',
                    builder: (context, state) => const EconomicDictionaryPage(),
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
                    builder: (context, state) =>
                        const ReportsPage(initialTab: 0),
                    routes: [
                      GoRoute(
                        path: 'pnl',
                        builder: (context, state) =>
                            const ReportsPage(initialTab: 0),
                      ),
                      GoRoute(
                        path: 'margin',
                        builder: (context, state) =>
                            const ReportsPage(initialTab: 1),
                      ),
                      GoRoute(
                        path: 'cashflow',
                        builder: (context, state) =>
                            const ReportsPage(initialTab: 2),
                      ),
                      GoRoute(
                        path: 'balance',
                        builder: (context, state) =>
                            const ReportsPage(initialTab: 3),
                      ),
                      GoRoute(
                        path: 'payroll-taxes',
                        builder: (context, state) => const PayrollTaxesPage(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'history',
                    builder: (context, state) => const DecisionHistoryPage(),
                    routes: [
                      GoRoute(
                        path: 'detail',
                        builder: (context, state) {
                          final data = state.extra is Map<String, dynamic>
                              ? state.extra as Map<String, dynamic>
                              : null;
                          return DecisionDetailPage(data: data);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'scenarios',
                    builder: (context, state) => const ScenarioAnalysisPage(),
                  ),
                  GoRoute(
                    path: 'efficiency',
                    builder: (context, state) => const EfficiencyPage(),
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
                    builder: (context, state) => const SettingsPage(),
                  ),
                  GoRoute(
                    path: 'saves',
                    builder: (context, state) => const SavesPage(),
                  ),
                  GoRoute(
                    path: 'about',
                    builder: (context, state) => const AboutPage(),
                  ),
                ],
              ),
            ],
          ),

          // Branch 5: Учебные кейсы
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.cases,
                builder: (context, state) => const CasesLauncherPage(),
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

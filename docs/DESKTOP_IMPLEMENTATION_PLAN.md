# План реализации ПК-версии «Экономической лаборатории» и контекст для агента

> **Назначение файла:** самодостаточный контекст и пошаговый план задач (`D01`–`D12`) для следующего чата-реализатора.
> Перед стартом **обязательно** прочитать: `AGENTS.md`, `docs/DESKTOP_UX_AND_REALISM_SPEC.md` и макеты в `mockups_desktop/`.

---

## 1. Технический снимок проекта (проверено 2026-12-09)

- **Стек:** Flutter `3.38.7` / Dart `3.10.7`, `flutter_bloc ^9.1.1`, `equatable ^3.0.0`, `go_router ^17.5.0`, `fl_chart ^1.3.1`, `intl ^0.20.3`, `flutter_math_fork ^0.7.4`, `path_provider ^2.1.6`.
- **Готовность среды Windows:** `flutter doctor` — **0 ошибок**, `[√] Visual Studio - develop Windows apps (Visual Studio Build Tools 2022)` установлен и готов! Папки `windows/` в проекте ещё нет — создаётся в задаче `D01`.
- **Текущее состояние кода:** все базовые этапы (`T00`–`T50`, `B01`–`B09`, `E01`–`E06`, `U01`–`U04`, `Fix1`–`Fix5`) выполнены.
  - `flutter analyze`: **0 замечаний**.
  - `flutter test`: **696 тестов проходят**.
- **Новые десктопные макеты (уже в репозитории):**
  - `mockups_desktop/desktop_01_dashboard.jpg` — Пульт предприятия
  - `mockups_desktop/desktop_02_management.jpg` — Управление предприятием (Split-View)
  - `mockups_desktop/desktop_03_event_modal.jpg` — Экономическое событие (модалка 2 колонки)
  - `mockups_desktop/desktop_04_analytics.jpg` — Отчёты и аналитика (ОПиУ + CVP + РБ)
  - `mockups_desktop/desktop_05_textbook.jpg` — Экономическая книга (3-панельная)
  - `mockups_desktop/desktop_06_cases_launcher.jpg` — Запуск и учебные кейсы

---

## 2. Критические ограничения и ловушки (ПРОЧИТАТЬ ПЕРЕД ПРАВКАМИ!)

1. **Защищённые файлы (`AGENTS.md §4`):**
   - **НЕ ИЗМЕНЯТЬ:** `AGENTS.md`, `docs/ECONOMIC_MODEL.md`, `docs/ARCHITECTURE.md`, `docs/SCREENS.md`, `docs/BOOK.md`, `docs/book/**`, `docs/EVENTS.md`, `docs/source/**`, `mockups/**`, `test/engine/reference/**`.
   - Рабочие новые документы — `docs/DESKTOP_UX_AND_REALISM_SPEC.md`, `docs/DESKTOP_IMPLEMENTATION_PLAN.md`, `docs/STATUS.md` (обновлять журнал после каждой задачи `D01`–`D12`).
2. **Адаптивный брейкпоинт строго `kDesktopBreakpoint = 960.0`!**
   - Все существующие widget-тесты (включая `test/app/router_test.dart`, который ищет `Key('nav_destination_home')`, `Key('nav_destination_simulator')` и т.д.) запускаются на дефолтном тестовом размере Flutter **`800×600`**.
   - Поэтому при `MediaQuery.sizeOf(context).width < 960.0` **обязательно рендерить существующую мобильную ветку** со всеми текущими `Key(...)`! При `width >= 960.0` — новый десктопный интерфейс.
   - Новые десктопные widget-тесты запускать с явным viewport:
     ```dart
     tester.view.physicalSize = const Size(1440, 900);
     tester.view.devicePixelRatio = 1.0;
     addTearDown(tester.view.resetPhysicalSize);
     addTearDown(tester.view.resetDevicePixelRatio);
     ```
3. **100% обратная совместимость движка (`SimSettings.defaults()`):**
   - Все новые флаги в `RealismSettings` по умолчанию = **`false`** (`SimDifficulty.textbook`), чтобы `month_audit_test.dart`, `determinism_test.dart`, `scenario_e_test.dart` и все 696 тестов не изменили ни одной копейки!
   - Любое новое поле в `Enterprise`, `EmployeeState`, `SimSettings`, `SimulationSave` должно иметь дефолтное значение в `fromJson` (обратная совместимость со старыми сохранениями).
   - `EventsCatalog.all` (12 событий) не ломать; новые 5 событий (`E13`–`E17`) держать в `RealisticEventsCatalog.all` и регистрировать в `Simulation.fromPreset` только при `settings.realism.realisticWearAndEvents == true`.
4. **Чистота `lib/engine/` (`test/engine/purity_test.dart`):**
   - Запрещены `package:flutter`, `dart:io`, `dart:ui`, `DateTime.now(`, `Random(`, `Stopwatch(`, `Timer(`.
   - В `lib/features/` запрещены прямые вызовы `.ledger.post(` и захардкоженные `Color(0xFF...)` — все цвета строго в `lib/app/theme/app_colors.dart`.
5. **Никаких новых pub-пакетов без запроса пользователю (`AGENTS.md §5`):**
   - Минимальный размер окна Windows (`1120×720`) и начальный размер (`1360×840`) задаются нативно в `windows/runner/main.cpp` и `windows/runner/win32_window.cpp` (`WM_GETMINMAXINFO`) без внешних плагинов.
   - Экспорт отчётов в `.csv` / `.md` делается через стандартный `dart:io` + `path_provider` (`getApplicationDocumentsDirectory`).
6. **Обязательная проверка после КАЖДОЙ задачи (`D01`–`D12`):**
   ```powershell
   dart format --set-exit-if-changed lib test
   flutter analyze
   flutter test
   ```
   Один шаг (`Dxx`) = один чистый коммит `Dxx: краткое описание` + обновление `docs/STATUS.md`.

---

## 3. Пошаговый план задач (`D01`–`D12`)

### Этап I. Инфраструктура ПК и ядро «Живого предприятия» (Engine + Windows)

#### `D01` — Поддержка Windows Desktop и настройка нативного окна
- **Сделать:**
  1. Выполнить `flutter create --platforms=windows .` (не затирая `lib/`, `test/`, `docs/`, `pubspec.yaml`, `AGENTS.md`).
  2. Настроить в `windows/runner/main.cpp` заголовок окна `Экономическая лаборатория`, стартовый размер `1360×840` (с центрированием на экране).
  3. В `windows/runner/win32_window.cpp` обработать `WM_GETMINMAXINFO`: минимальный размер окна `1120×720` (с учётом DPI).
  4. Добавить в `lib/core/layout/breakpoints.dart`: `const double kDesktopBreakpoint = 960.0;` и хелпер `bool isDesktopLayout(BuildContext context)`.
  5. Проверить сборку `flutter build windows --debug`.
- **Готово, когда:** `flutter build windows --debug` собирается без ошибок, 696 тестов зелёные, `flutter analyze` = 0.

#### `D02` — Прозрачность финансов, «Конвейер пекарни» и «Пульс предприятия» (чистый Dart)
- **Создать в `lib/engine/reports/`:**
  1. `cash_reserve.dart` — `CashReserveBreakdown` (`accruedPayrollAndContributions`, `vatAndTaxesReserve`, `suppliersPayable`, `nextLoanAnnuity`, `reservedTotal`, `freeCash`) + `computeCashReserve(Enterprise)` + `computeEstimatedFullMonthProfit(Enterprise)`.
  2. `bakery_pipeline.dart` — `BakeryPipelineSnapshot` (4 этапа: `supply`, `capacity`, `production`, `sales`, статусы `ok/warning/danger`, узкое место).
  3. `business_pulse.dart` — `PulseSignal` (`role`, `severity`, `message`, `actionLabel`, `actionRoute`) + `buildBusinessPulse(Enterprise)`.
- **Обновить:** `lib/features/simulation/bloc/simulation_state.dart` — расширить `SimView` полями `freeCash`, `cashReserve`, `estimatedFullMonthProfit`, `pipelineSnapshot`, `pulseSignals`, `weatherLabel` (с дефолтами, чтобы не сломать существующие конструкторы в тестах!), плюс новое событие `StepOneDayRequested` в `SimulationBloc` (для кнопки `+1 д.` и клавиши `.`).
- **Тесты:** `test/engine/d02_transparency_and_pulse_test.dart` (проверка `freeCash < cash` в январе до выплаты ФОТ/НДС, проверка генерации сигналов при порче > 6% и при `freeCash < 0`, проверка `StepOneDayRequested`).

#### `D03` — Механики «Живого предприятия» ч. 1: `RealismSettings`, холодный старт, репутация, вечерняя уценка и погода
- **Создать/изменить в `lib/engine/`:**
  1. `lib/engine/settings/realism_settings.dart` (`SimDifficulty`, `RealismSettings` с `textbook()`, `realistic()`, `hard()`, `toJson/fromJson`). Встроить `final RealismSettings realism;` в `SimSettings` (default: `const RealismSettings.textbook()`).
  2. `lib/engine/decisions/decision.dart` + `decision_applier.dart`: добавить `SetEveningDiscount(date, discountPercent)` (`0.0 / 0.20 / 0.30 / 0.40`).
  3. `lib/engine/model/enterprise.dart`: поля `eveningDiscountPercent`, `consecutiveStockoutDays`, `sanitationScore`, `dailyUnmetDemand`, `dailyEveningDiscountSales`, `weatherToday` (сериализуемые с дефолтами!).
  4. `lib/engine/systems/demand_system.dart`: холодный старт `rampCoeff` (0.62 → 1.0 за 75 дн.), погода (`Rng` поток `'weather'`), якорный эффект батона, каннибализация при вечерней скидке ≥ 30%.
  5. `lib/engine/systems/sales_system.dart`: расчёт `dailyUnmetDemand`, память репутации от дефицита и санитарии, блок вечерней уценки до `SpoilageSystem` с корректными проводками и НДС.
- **Тесты:** `test/engine/d03_realism_part1_test.dart` (холодный старт, деградация репутации при 3 днях пустых полок, работа вечерней уценки с сохранением баланса `Активы == Пассивы`, детерминизм на ×1 и ×64, неизменность `textbook` режима).

#### `D04` — Механики «Живого предприятия» ч. 2: живой персонал, срок годности сырья, старение ОС и события `E13`–`E17`
- **Изменить/создать в `lib/engine/`:**
  1. `lib/engine/model/employee.dart`: `hiredDayIndex` (default `-30`), `sickDaysRemaining` (default `0`).
  2. `lib/engine/model/material_lot.dart` + `enterprise.dart`: FIFO-партии скоропортящегося сырья (`butter` 14 дн., `egg` 10 дн.), `bakerFatigue`, `dailyDefectQty`, `supplierPrepayPenaltyUntilDay`.
  3. `resources_system.dart`, `production_system.dart`, `sales_system.dart`: адаптация новичка (14 дн. × `0.75`), накопление усталости и больничные (`staff_sick`), производственный брак (`Дт 90.Списания Кт 43`), коэффициент пропускной способности от кассиров (`1.0 / 0.75 / 0.20`), влияние уборщика на `sanitationScore`.
  4. `day_start_system.dart`, `payments_system.dart`: списание просроченных партий сырья (`Дт 90.Списания Кт 10`), санкция поставщика (30 дн. предоплаты при просрочке > 3 дн.), сезонная волна цен масла/яиц.
  5. `equipment_wear_system.dart`: при `realisticWearAndEvents == true` ТО восстанавливает `+0.025` вместо `+0.05`; при состоянии печи `< 0.75` энергия на выпечку `+10%`.
  6. `events_system.dart`: поддержка `autoHolidayPlan` для `E11`.
  7. `lib/engine/events/catalog/realistic_events_catalog.dart`: 5 событий `E13`–`E17` (проверка санстанции, сбой терминала, индексация аренды, скачок масла/яиц, предложение супермаркета). Подключение в `Simulation.fromPreset` при `settings.realism.realisticWearAndEvents == true`.
- **Тесты:** `test/engine/d04_realism_part2_test.dart` (проверка каждой из 5 новых механик + 5 событий + 1-летний прогон в `realistic` режиме подтверждает: печь стареет ниже 80%, `freeCash` реалистично напрягает, баланс сходится каждый день!).

#### `D05` — Движок учебных кейсов (`lib/engine/cases/`)
- **Создать:**
  1. `case_definition.dart` (`CaseDefinition`, `CaseGoalDefinition`, `CaseGoalStatus`, `CaseEvaluationResult`).
  2. `cases_catalog.dart` (4 кейса: `case_01_start`, `case_02_shock`, `case_03_capex`, `case_04_crisis` по таблице из `DESKTOP_UX_AND_REALISM_SPEC.md §4` + хелпер `createSimulationForCase(CaseDefinition, {SimDifficulty?, int seed})`).
  3. `case_evaluator.dart` (чистый расчёт прогресса всех целей KPI и флага завершения срока кейса).
- **Обновить:** `Enterprise` (`activeCaseId`), `SimulationBloc` (`CaseStarted` событие + оценка кейса в `SimView.caseEvaluation`), `SaveStorage` / `SimulationSave` (сохранение `activeCaseId`).
- **Тесты:** `test/engine/d05_cases_test.dart` (инициализация всех 4 кейсов, стартовый баланс сходится у всех 4, оценка KPI и финализация кейса).

---

### Этап II. Десктопный UI/UX (по макетам `mockups_desktop/`)

#### `D06` — Адаптивный Desktop Shell, верхняя командная панель и горячие клавиши
- **Референс:** каркас на всех `mockups_desktop/desktop_01..06.jpg`.
- **Создать/изменить:**
  1. `lib/app/widgets/desktop_sidebar.dart` — левый сайдбар 220px (5 основных пунктов + Сохранения и Настройки внизу, сворачиваемый на `960–1180px`).
  2. `lib/app/widgets/top_command_bar.dart` — постоянная верхняя панель 60px (название, статус, кейс-бейдж, погода, дата, Пауза/Пуск, скорости `×1/×4/×8/×32/×64`, `+1 д.`, `До события`, `Конец мес.`, двойной кошелёк с поповером разбивки резерва, уведомления, кнопка Сохранить).
  3. `lib/app/widgets/desktop_shortcuts.dart` — `Shortcuts`/`Actions` (`Space`, `1`–`5`, `.`, `Ctrl+S`), игнорирует ввод при фокусе в `EditableText`.
  4. `lib/app/scaffold.dart` + `lib/app/router.dart` — при `width >= 960` использовать `DesktopScaffold`, при `< 960` оставить прежний `NavigationBar`. Добавить маршрут `/cases` (`AppRoutePaths.cases`).
  5. Обновить `lib/app/theme/app_theme.dart` / `app_text_styles.dart` (табличные цифры `tabularFigures`, аккуратные 1px бордеры карточек для десктопа, плотная читабельная типографика).
- **Тесты:** `test/features/desktop/d06_desktop_shell_test.dart` (на `1440×900` рендерится сайдбар и `TopCommandBar`, работают переходы и `Space`; на `800×600` рендерится мобильный `NavigationBar` — `router_test.dart` зелёный!).

#### `D07` — Десктопный «Пульт предприятия» (Dashboard)
- **Референс:** `mockups_desktop/desktop_01_dashboard.jpg`.
- **Создать в `lib/features/simulation/widgets/desktop/`:**
  1. `desktop_dashboard_view.dart` — 2-колоночный layout (4 KPI сверху, ~68% слева, ~32% инспектор справа).
  2. `bakery_pipeline_card.dart` — 4-этапный интерактивный «Конвейер пекарни · Сегодня» со стрелками и переходами по клику в соответствующие вкладки `/simulator/management/...`.
  3. `desktop_cashflow_chart_card.dart` — 30-дневный график денег (`fl_chart`) с красной зоной < 0, вертикальными пинами платежей (`Аванс`, `НДС`, `Зарплата`) и hover-тултипом.
  4. `desktop_inspector_column.dart` — карточки «Цели учебного кейса» (или «Здоровье и репутация»), «Ближайшие платежи (7 дн.)» и «Пульс предприятия» с кнопками быстрого действия.
- **Подключить:** в `SimulationPage` (при `isDesktopLayout(context)` рендерить `DesktopDashboardView` вместо мобильного вертикального списка).
- **Тесты:** `test/features/desktop/d07_desktop_dashboard_test.dart`.

#### `D08` — Десктопное «Управление предприятием» (Split-View + Desktop-диалоги + Вечерняя уценка)
- **Референс:** `mockups_desktop/desktop_02_management.jpg`.
- **Создать/изменить в `lib/features/management/`:**
  1. `widgets/desktop/desktop_management_view.dart` — подвкладки сверху, Split-View (левая колонка ~58% контролы выбранной вкладки, правая ~42% закреплённая `DesktopPreviewPanel` с таблицей «Было → Станет → Δ», мини-графиком двух линий, выводом «Почему так», кнопками `Применить со следующего дня` / `Сбросить`).
  2. `widgets/evening_discount_card.dart` — управление вечерней уценкой (`Выкл / −20% / −30% / −40%`) на вкладке «Цены и спрос» + интеграция в `ManagementCubit`.
  3. Добавить индикаторы усталости/ролей в `StaffTab` и срока годности/санкций в `PurchasesTab`.
  4. Хелпер `showAdaptiveActionSheet(context, child)` в `lib/core/widgets/app_bottom_sheet.dart`: на `< 960px` — `showModalBottomSheet`, на `≥ 960px` — центрированный `showDialog` (`maxWidth: 560px`, скругление 16px, кнопка закрытия `×`). Перевести на него `OrderSheet`, `HireSheet`, `FireEmployeeSheet`, `RepairEquipmentSheet`, `LoanSheet`, `SupplyRuleSheet`.
- **Тесты:** `test/features/desktop/d08_desktop_management_test.dart`.

#### `D09` — Десктопный экран событий (2-колоночная модалка + вилка риска + шторка урока)
- **Референс:** `mockups_desktop/desktop_03_event_modal.jpg`.
- **Создать/изменить в `lib/features/events/`:**
  1. `widgets/desktop_event_modal.dart` — центрированное 2-колоночное окно (`maxWidth: 1120px`) поверх затемнённого фона: слева баннер + описание + «Ключевые цифры» + кнопка «Открыть урок L0X рядом →»; справа карточки вариантов + нижняя панель «Принять выбранное решение».
  2. В `EventChoiceCard`: при `settings.realism.uncertainEventForecasts == true` отображать оценочную вилку (`±15%`, округлённую до 50 Br) + явный денежный отток вместо точного спойлера; в режиме `textbook` сохранять прежний точный вывод.
  3. Выезжающая боковая шторка `LessonSideSheet` (`520px` справа поверх события), показывающая теорию и формулы нужного урока без потери контекста события.
  4. Десктопный 2-колоночный `DecisionResultPage` («До / Без решения / Ваше решение» + динамический разбор).
- **Тесты:** `test/features/desktop/d09_desktop_event_test.dart`.

#### `D10` — Десктопная «Аналитика и отчёты» (2 колонки + сравнение периодов + экспорт)
- **Референс:** `mockups_desktop/desktop_04_analytics.jpg`.
- **Создать/изменить в `lib/features/reports/` и `lib/features/scenarios/`:**
  1. `view/desktop_analytics_workspace.dart` — единая панель из 9 подвкладок (`ОПиУ`, `Маржинальный (CVP)`, `ДДС`, `Баланс`, `Эффективность`, `Зарплата и налоги`, `Календарь платежей`, `Сценарии`, `История`), селектор периода + тумблер «Сравнение с прошлым месяцем» + кнопка «Экспорт (.md / .csv)».
  2. 2-колоночная компоновка отчётов: слева таблица (с колонками текущего, прошлого периода и `% Δ`; клик по строке показывает попап проводок и формулы), справа — график CVP-безубыточности (или график баланса/ДДС) и сетка 6 нормативов РБ (`ROS`, `ROE`, `Фондоотдача`, `К1`, `К2`, `К3`).
  3. `lib/core/export/report_exporter.dart` — экспорт закрытого или текущего отчёта в аккуратный `.csv` и `.md` файл (через `path_provider` + `dart:io`).
  4. Десктопная 2-колоночная раскладка для `ScenarioAnalysisPage` и `EfficiencyPage`.
- **Тесты:** `test/features/desktop/d10_desktop_analytics_test.dart`.

#### `D11` — 3-панельная «Экономическая книга»
- **Референс:** `mockups_desktop/desktop_05_textbook.jpg`.
- **Создать/изменить в `lib/features/book/`:**
  1. `view/desktop_book_studio_page.dart` — 3-панельный layout на `≥ 960px`:
     - Панель 1 (`240px`): поиск по темам/терминам, прогресс чтения, дерево 12 разделов, кнопка «Словарь (91)» (переключает центральную+правую область в режим словаря).
     - Панель 2 (`~44%`): ридер выбранного урока (теория, LaTeX-формулы, пример на пекарне, «Разбор по шагам» и «Вывод»).
     - Панель 3 (`~36%`): закреплённая живая мини-симуляция `MiniSimWidget` для выбранного урока с тумблером «Данные моей пекарни», слайдерами, графиком и кнопками «Пройти тест урока →» (модальный квиз) и «Применить в управлении».
  2. Подключить в `BookPage` (на `≥ 960px` открывается `DesktopBookStudioPage`, на `< 960px` остаётся прежний мобильный `BookPage`).
- **Тесты:** `test/features/desktop/d11_desktop_book_test.dart`.

#### `D12` — Экран «Запуск и учебные кейсы», «Итоги кейса», финальный аудит и релизная сборка Windows
- **Референс:** `mockups_desktop/desktop_06_cases_launcher.jpg`.
- **Создать/изменить:**
  1. `lib/features/cases/view/cases_launcher_page.dart` — переключатель «Учебные кейсы / Свободная лаборатория / Сохранения», сетка `2×2` карточек кейсов слева, панель выбора реалистичности (`По методичке / Реалистичный / Жёсткий`) и стартовых параметров справа, кнопка запуска.
  2. `lib/features/cases/view/case_debrief_dialog.dart` — модальное окно «Итоги учебного кейса» по завершении срока кейса с чеклистом KPI, динамикой и экспортом `.md` справки для преподавателя.
  3. Интеграция авто-запуска экрана `/cases` на ПК, если при старте `SimulationStatus.idle` (вместо мобильного `FirstLaunchPage` на `≥ 960px`).
  4. Сквозной интеграционный тест на ПК-viewport (`1440×900`): запуск Кейса 2 → прогон 60 дней → принятие решения в Split-View → проверка отчётов и книги.
  5. Финальная проверка:
     ```powershell
     dart format --set-exit-if-changed lib test
     flutter analyze
     flutter test
     flutter build windows --release
     ```
  6. Обновление `docs/STATUS.md` с точным выводом всех проверок и путём к собранному `build/windows/x64/runner/Release/economic_lab.exe`.

---

## 4. Готовый стартовый промпт для нового чата («гидроген»)

Скопируйте и отправьте в новый чат:

```text
Прочитай в строгом порядке:
1. AGENTS.md
2. docs/STATUS.md
3. docs/DESKTOP_UX_AND_REALISM_SPEC.md
4. docs/DESKTOP_IMPLEMENTATION_PLAN.md
5. Макеты в mockups_desktop/ (desktop_01_dashboard.jpg .. desktop_06_cases_launcher.jpg)

Твоя цель — перенести «Экономическую лабораторию» на Windows Desktop и реализовать новый десктопный UI/UX, 7 механик «Живого предприятия» и 4 учебных кейса строго по плану задач D01–D12 из docs/DESKTOP_IMPLEMENTATION_PLAN.md.

Ключевые правила:
- НЕ изменять защищённые файлы из AGENTS.md §4 (docs/ECONOMIC_MODEL.md, mockups/**, test/engine/reference/** и т.д.).
- Все 696 существующих тестов ОБЯЗАНЫ оставаться зелёными (используй адаптивный брейкпоинт kDesktopBreakpoint = 960.0 и SimSettings.defaults() с RealismSettings.textbook()).
- Выполняй задачи строго по очереди (D01, затем D02, ...). После каждой задачи прогоняй `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, обновляй docs/STATUS.md, делай коммит `Dxx: ...` и выдавай краткий отчёт по шаблону AGENTS.md §8.

Начни с задачи D01 (или напиши короткий план и приступай к D01–D05).
```

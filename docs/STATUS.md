# Статус проекта

> Обновляется агентом в конце каждой задачи. Пишется только то, что проверено командами. Непроверенное помечается «НЕ ПРОВЕРЕНО».

## Текущее состояние

- Последняя готовая задача: T15
- Следующая задача: T16
- `flutter analyze`: 0 замечаний (No issues found!)
- `flutter test`: 210 тестов прошло, 0 упало (All tests passed!)

## Журнал задач

| Задача | Статус | Дата | Проверки | Ревью | Комментарий |
|---|---|---|---|---|---|
| T00 | готово | 2026-11-21 | format ok, analyze 0, test 2/2 pass, apk debug ok | — | Каркас проекта, зависимости, чистота движка |
| T01 | готово | 2026-11-21 | format ok, analyze 0, test 27/27 pass | — | Тема приложения, палитра TZ §2, typography, spacing, formatMoney, dateFormat |
| T02 | проверено | 2026-11-21 | format ok, analyze 0, test 42/42 pass | reviewer r3 ok | Навигация go_router со StatefulShellRoute, 5 вкладок, catch-all & errorBuilder без сбоев popRoute GoRouter 17, fullscreenDialog оверлеи, PopScope на оверлеях и 404, re-tap active tab reset |
| T03 | готово | 2026-11-21 | format ok, analyze 0, test 111/111 pass | — | Библиотека из 11 общих виджетов (KpiCard, SectionCard, PageHeader, ChipTabs, SegmentedTabs, StatusBanner, ForecastBadge, ValueRow, MoneyText, AppBottomSheet, StepperField, EmptyState), витрина /debug/widgets, 69 новых widget-тестов |
| T10 | готово | 2026-11-21 | format ok, analyze 0, test 131/131 pass | — | extension type Money(int kopecks), целые bp для ставок, allocate (Hare-Niemeyer), НДС, parse, fromByn, 20 новых unit-тестов |
| T11 | готово | 2026-11-21 | format ok, analyze 0, test 139/139 pass | — | PCG32 (64-битный детерминированный ГПСЧ, 32-битные чанки для VM/Web), forDay, nextDouble, nextInt, uniform, chance, 8 новых unit-тестов |
| T12 | готово | 2026-11-21 | format ok, analyze 0, test 152/152 pass | — | SimDate (чистый Dart, Rata Die), високосные годы, dayIndex, 10 праздников РБ, Радуница (2026: 21 апреля, 2027: 11 мая), предпраздничные дни §7, 13 новых unit-тестов |
| T13 | готово | 2026-11-21 | format ok, analyze 0, test 181/181 pass | — | Формулы CVP, затрат и цен: FormulaResult<T>, F001-F002, F147-F167, F197, F218, контрпример аудита (P=100, v=70, F=100 -> Q0_теор 3.333, Q0_цел 4, B0_теор 333.33, B0_цел 400), 29 новых unit-тестов |
| T14 | готово | 2026-11-21 | format ok, analyze 0, test 192/192 pass | — | Формулы основных средств и амортизации: F055–F085, 4 метода амортизации (линейный, кумулятивный СЧЛ, уменьшаемого остатка с правилом последнего года, производительный), сумма амортизаций за срок равна амортизируемой стоимости до копейки, остаток >= ликвидационной, 11 новых unit-тестов |
| T15 | готово | 2026-11-21 | format ok, analyze 0, test 210/210 pass | — | Формулы труда, зарплаты и оборотных средств: F086–F141, численность с ceil, F087 vs F088 (чел./шт. vs чел.-ч/шт.), шкала подоходного налога 13%/25%/30% с переходами 350k и 600k, ФСЗН 34% + 1%, Белгосстрах 0.6%, оборачиваемость D=360 и D=180, пример 525 000 из F141, 18 новых unit-тестов |

## Открытые вопросы

_Агент записывает сюда всё, что не смог решить по документам. Человек отвечает здесь же._

- (пусто)

## Известные проблемы

- (пусто)

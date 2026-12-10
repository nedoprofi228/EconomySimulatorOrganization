import 'dart:math' as math;

import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/sample_lesson.dart';
import '../../../engine/model/game_event.dart';
import '../../../engine/simulation.dart';
import '../models/event_forecast.dart';
import 'event_choice_card.dart';
import 'event_key_figures_card.dart';
import 'lesson_side_sheet.dart';

/// Центрированное 2-колоночное окно экономического события для ПК
/// (`mockups_desktop/desktop_03_event_modal.jpg`) с поддержкой вилки риска
/// и боковой шторки урока [LessonSideSheet].
class DesktopEventModal extends StatefulWidget {
  final GameEvent event;
  final Simulation? simulation;
  final String dateStr;
  final String categoryBadge;
  final Widget banner;
  final String lessonTitle;
  final Map<String, EventChoiceForecast> forecasts;
  final String selectedChoiceId;
  final bool isSubmitting;
  final ValueChanged<String> onSelectChoice;
  final VoidCallback? onApplyDecision;
  final Map<String, String>? keyFiguresOverride;
  final Widget? extraLeftSection;

  const DesktopEventModal({
    super.key,
    required this.event,
    required this.simulation,
    required this.dateStr,
    required this.categoryBadge,
    required this.banner,
    required this.lessonTitle,
    required this.forecasts,
    required this.selectedChoiceId,
    required this.isSubmitting,
    required this.onSelectChoice,
    required this.onApplyDecision,
    this.keyFiguresOverride,
    this.extraLeftSection,
  });

  @override
  State<DesktopEventModal> createState() => _DesktopEventModalState();
}

class _DesktopEventModalState extends State<DesktopEventModal> {
  bool _lessonSheetOpen = false;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isUncertain =
        widget
            .simulation
            ?.enterprise
            .settings
            .realism
            .uncertainEventForecasts ??
        false;
    final rawLessonId = widget.event.lessonId ?? 'L01';
    final resolvedLesson = getLessonById(rawLessonId);
    final lessonCode = rawLessonId.startsWith('L')
        ? rawLessonId
        : (resolvedLesson != null ? 'Урок ${resolvedLesson.number}' : 'L01');

    final maxHeight = math.min(screenSize.height * 0.90, 780.0);

    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              key: const Key('desktop_event_modal'),
              constraints: BoxConstraints(
                maxWidth: 1120,
                maxHeight: math.max(460.0, maxHeight),
              ),
              child: Material(
                color: AppColors.surface,
                elevation: 18,
                shadowColor: AppColors.textPrimary.withValues(alpha: 0.22),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Шапка модального окна
                    _buildHeader(lessonCode),
                    const Divider(height: 1),

                    // Основная 2-колоночная область
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Левая колонка: баннер, описание, ключевые цифры, карточка урока
                          Expanded(
                            flex: 48,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  widget.banner,
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    widget.event.description,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                  if ((widget.keyFiguresOverride ??
                                              widget.event.keyFigures) !=
                                          null &&
                                      (widget.keyFiguresOverride ??
                                              widget.event.keyFigures)!
                                          .isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    EventKeyFiguresCard(
                                      keyFigures:
                                          (widget.keyFiguresOverride ??
                                          widget.event.keyFigures)!,
                                    ),
                                  ],
                                  if (widget.extraLeftSection != null) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    widget.extraLeftSection!,
                                  ],
                                  const SizedBox(height: AppSpacing.md),
                                  _buildLessonBanner(
                                    lessonCode: lessonCode,
                                    lessonTitle:
                                        resolvedLesson?.title ??
                                        widget.lessonTitle,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const VerticalDivider(width: 1),

                          // Правая колонка: карточки управленческих вариантов
                          Expanded(
                            flex: 52,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Выберите управленческое решение',
                                          style: AppTextStyles.titleMedium,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceSubtle,
                                          borderRadius:
                                              AppSpacing.borderRadiusPill,
                                          border: Border.all(
                                            color: AppColors.cardBorder,
                                          ),
                                        ),
                                        child: Text(
                                          isUncertain
                                              ? 'Вилка ±15% · 30 дней'
                                              : 'Прогноз 30 дней · Оценка модели',
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                                color: AppColors.textSecondary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  for (final choice
                                      in widget.event.choices) ...[
                                    EventChoiceCard(
                                      choice: choice,
                                      isSelected:
                                          widget.selectedChoiceId == choice.id,
                                      forecast: widget.forecasts[choice.id],
                                      defaultForecast:
                                          widget.event.defaultChoiceId !=
                                                  null &&
                                              choice.id !=
                                                  widget.event.defaultChoiceId
                                          ? widget.forecasts[widget
                                                .event
                                                .defaultChoiceId]
                                          : null,
                                      uncertainForecasts: isUncertain,
                                      showRiskChip: true,
                                      onTap: () {
                                        if (!choice.isEnabled ||
                                            widget.isSubmitting) {
                                          return;
                                        }
                                        widget.onSelectChoice(choice.id);
                                      },
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                  ],
                                  if (isUncertain) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Вилка ±15% (оценка до 50 Br) · возможны рыночные колебания',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Нижняя панель действия
                    const Divider(height: 1),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Боковая шторка урока 520px поверх модалки события
        if (_lessonSheetOpen) ...[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _lessonSheetOpen = false),
              child: Container(color: AppColors.scrim),
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            child: LessonSideSheet(
              lessonId: rawLessonId,
              fallbackTitle: widget.lessonTitle,
              onClose: () => setState(() => _lessonSheetOpen = false),
              onOpenFullLesson: () {
                setState(() => _lessonSheetOpen = false);
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.go('/book/lesson?id=$rawLessonId');
                }
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHeader(String lessonCode) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      color: AppColors.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 3,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        widget.categoryBadge,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.warningDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Экономическое событие',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.event.title,
                  style: AppTextStyles.headlineMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 6,
            ),
            decoration: const BoxDecoration(
              color: AppColors.warningLight,
              borderRadius: AppSpacing.borderRadiusPill,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.pause_rounded,
                  size: 16,
                  color: AppColors.warningDark,
                ),
                const SizedBox(width: 6),
                Text(
                  'Время на паузе · ${widget.dateStr}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.warningDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonBanner({
    required String lessonCode,
    required String lessonTitle,
  }) {
    return Container(
      key: const Key('desktop_event_lesson_card'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.primaryLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              color: AppColors.primaryDark,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Разобраться в теме:',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '$lessonCode «$lessonTitle»',
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            key: const Key('desktop_event_open_lesson_btn'),
            onPressed: () => setState(() => _lessonSheetOpen = true),
            child: const Text('Открыть рядом →'),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      color: AppColors.surfaceSubtle,
      child: Row(
        children: [
          Expanded(
            child: Text(
              'После выбора откроется подробный разбор «До / Без решения / Ваше решение»',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          FilledButton.icon(
            key: const Key('desktop_event_apply_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
            ),
            onPressed: widget.onApplyDecision,
            icon: const Icon(
              Icons.check_rounded,
              color: AppColors.textOnPrimary,
            ),
            label: Text(
              'Принять решение',
              style: AppTextStyles.titleSmall.copyWith(
                color: AppColors.textOnPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

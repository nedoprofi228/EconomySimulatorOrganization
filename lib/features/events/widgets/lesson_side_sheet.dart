import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/sample_lesson.dart';
import '../../book/models/book_models.dart';
import '../../book/widgets/block_renderers.dart';

/// Выезжающая справа учебная панель урока (`520px`), открываемая поверх события
/// или результата решения без потери контекста и выбранного варианта.
class LessonSideSheet extends StatefulWidget {
  final String lessonId;
  final String fallbackTitle;
  final VoidCallback onClose;
  final VoidCallback? onOpenFullLesson;

  const LessonSideSheet({
    super.key,
    required this.lessonId,
    required this.fallbackTitle,
    required this.onClose,
    this.onOpenFullLesson,
  });

  @override
  State<LessonSideSheet> createState() => _LessonSideSheetState();
}

class _LessonSideSheetState extends State<LessonSideSheet> {
  int _filterIndex = 0; // 0: теория и формулы, 1: весь урок

  @override
  Widget build(BuildContext context) {
    final lesson = getLessonById(widget.lessonId) ?? kSampleLesson;
    final theoryBlocks = lesson.blocks
        .where((b) => b is! MiniSimBlock && b is! QuizBlock)
        .toList(growable: false);

    final filteredBlocks = _filterIndex == 0
        ? theoryBlocks
              .where(
                (b) =>
                    b is TextBlock ||
                    b is DefinitionBlock ||
                    b is FormulaBlock ||
                    b is WhyBlock,
              )
              .toList(growable: false)
        : theoryBlocks;

    final displayedBlocks = filteredBlocks.isNotEmpty
        ? filteredBlocks
        : theoryBlocks;

    final maxW = MediaQuery.sizeOf(context).width;
    final sheetWidth = math.min(520.0, maxW * 0.92);

    return Material(
      key: const Key('lesson_side_sheet'),
      color: AppColors.surface,
      elevation: 16,
      shadowColor: AppColors.textPrimary.withValues(alpha: 0.25),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppSpacing.radiusLg),
          bottomLeft: Radius.circular(AppSpacing.radiusLg),
        ),
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: SizedBox(
        width: sheetWidth,
        height: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Шапка шторки урока
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppSpacing.radiusLg),
                ),
                border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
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
                          'Урок ${lesson.number} · Теория и формулы',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lesson.title.isNotEmpty
                              ? lesson.title
                              : widget.fallbackTitle,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lesson.goal,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('lesson_side_sheet_close_btn'),
                    tooltip: 'Закрыть урок',
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),

            // Переключатель компактного режима шторки
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  ChoiceChip(
                    label: const Text('Ключевая теория и формулы'),
                    selected: _filterIndex == 0,
                    onSelected: (_) => setState(() => _filterIndex = 0),
                  ),
                  ChoiceChip(
                    label: const Text('С примером и выводами'),
                    selected: _filterIndex == 1,
                    onSelected: (_) => setState(() => _filterIndex = 1),
                  ),
                ],
              ),
            ),

            // Прокручиваемое содержание урока
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: displayedBlocks.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) =>
                    buildLessonBlock(displayedBlocks[index]),
              ),
            ),

            // Нижняя кнопка перехода или возврата к решению
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(AppSpacing.radiusLg),
                ),
                border: Border(top: BorderSide(color: AppColors.cardBorder)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onClose,
                      child: const Text(
                        'Вернуться к решению',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (widget.onOpenFullLesson != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: FilledButton.icon(
                        key: const Key('lesson_side_sheet_open_book_btn'),
                        onPressed: widget.onOpenFullLesson,
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text(
                          'В полную книгу',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

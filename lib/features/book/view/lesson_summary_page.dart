import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/lessons/lessons_catalog.dart';
import '../cubit/book_progress_cubit.dart';
import '../models/book_models.dart';

/// Экран итогов и выводов урока (макет /book/lesson/summary).
class LessonSummaryPage extends StatelessWidget {
  final String? lessonId;

  const LessonSummaryPage({super.key, this.lessonId});

  @override
  Widget build(BuildContext context) {
    final lesson = getLessonById(lessonId) ?? kLessonL01;
    final adviceBlocks = lesson.blocks.whereType<AdviceBlock>().toList();
    final mistakesBlocks = lesson.blocks.whereType<MistakesBlock>().toList();
    final whyBlocks = lesson.blocks.whereType<WhyBlock>().toList();
    final shortLessonId = lesson.id.replaceAll('L0', '').replaceAll('L', '');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Итоги урока', style: AppTextStyles.titleMedium),
            Text(
              'Урок ${lesson.number} · ${lesson.title}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: const [
          Offstage(offstage: true, child: Text('lesson_summary')),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Карточка цели и вывода
            Card(
              elevation: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.borderRadiusMd,
                side: BorderSide(color: AppColors.cardBorder),
              ),
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.xs),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle_outline,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Ключевые выводы',
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      lesson.goal,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Советы предпринимателю (AdviceBlock)
            if (adviceBlocks.isNotEmpty) ...[
              for (final advice in adviceBlocks) ...[
                Card(
                  elevation: 0,
                  color: AppColors.primarySurface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.borderRadiusMd,
                    side: BorderSide(color: AppColors.primaryLight),
                  ),
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lightbulb_outline,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                advice.title,
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...advice.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '• ',
                                  style: AppTextStyles.bodyMedium,
                                ),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textPrimary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],

            // Почему так происходит (WhyBlock)
            if (whyBlocks.isNotEmpty) ...[
              for (final why in whyBlocks) ...[
                Card(
                  elevation: 0,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.borderRadiusMd,
                    side: BorderSide(color: AppColors.cardBorder),
                  ),
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          why.title,
                          style: AppTextStyles.titleSmall.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          why.markdown,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],

            // Типичные ошибки (MistakesBlock)
            if (mistakesBlocks.isNotEmpty) ...[
              for (final mistake in mistakesBlocks) ...[
                Card(
                  elevation: 0,
                  color: AppColors.warningLight.withValues(alpha: 0.3),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.borderRadiusMd,
                    side: BorderSide(color: AppColors.warningLight),
                  ),
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.warningDark,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                mistake.title,
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.warningDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...mistake.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '• ',
                                  style: AppTextStyles.bodyMedium,
                                ),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textPrimary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],

            const SizedBox(height: AppSpacing.md),

            // Кнопка перехода к тесту
            FilledButton.icon(
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Отметить прочитанным и перейти к тесту'),
              onPressed: () {
                try {
                  context.read<BookProgressCubit>().markLessonRead(lesson.id);
                } catch (_) {}
                context.go('/book/quiz?id=qz_$shortLessonId');
              },
            ),
            const SizedBox(height: AppSpacing.sm),

            OutlinedButton(
              onPressed: () => context.go('/book/lesson?id=${lesson.id}'),
              child: const Text('Вернуться к теории урока'),
            ),
          ],
        ),
      ),
    );
  }
}

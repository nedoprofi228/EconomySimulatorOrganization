import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/sample_lesson.dart';
import '../cubit/book_progress_cubit.dart';
import '../models/book_models.dart';
import '../widgets/block_renderers.dart';

/// Экран теории урока экономической книги (макет 08_lesson_theory).
class LessonTheoryPage extends StatefulWidget {
  final Lesson? lesson;

  const LessonTheoryPage({super.key, this.lesson});

  @override
  State<LessonTheoryPage> createState() => _LessonTheoryPageState();
}

class _LessonTheoryPageState extends State<LessonTheoryPage> {
  late final Lesson _lesson;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _lesson = widget.lesson ?? kSampleLesson;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BookProgressCubit>().addRecent(_lesson.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _lesson.title,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Экономическая книга · Раздел 6',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 2,
            ),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Text(
              '08_lesson_theory',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          BlocBuilder<BookProgressCubit, BookProgress>(
            builder: (context, progress) {
              final isBookmarked = progress.isLessonBookmarked(_lesson.id);
              return IconButton(
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isBookmarked
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                tooltip: isBookmarked ? 'В закладках' : 'Добавить в закладки',
                onPressed: () {
                  context.read<BookProgressCubit>().toggleBookmark(_lesson.id);
                },
              );
            },
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const LinearProgressIndicator(
              value: 0.35,
              backgroundColor: AppColors.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 3,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Теория'),
                    selected: _selectedTabIndex == 0,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedTabIndex = 0);
                    },
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(
                    label: const Text('Формула'),
                    selected: _selectedTabIndex == 1,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedTabIndex = 1);
                    },
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(
                    label: const Text('Пример'),
                    selected: _selectedTabIndex == 2,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedTabIndex = 2);
                    },
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text('Симуляция'),
                    onPressed: () => context.go('/book/lesson/simulation'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.quiz_outlined, size: 16),
                    label: const Text('Тест'),
                    onPressed: () => context.go('/book/quiz'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: AppSpacing.screenPadding,
                children: [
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
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: AppSpacing.borderRadiusSm,
                                ),
                                child: Text(
                                  'Урок ${_lesson.number}',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: AppSpacing.borderRadiusSm,
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      size: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${_lesson.minutes} мин.',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _lesson.heroTitle,
                            style: AppTextStyles.headlineMedium.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Цель: ${_lesson.goal}',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._lesson.blocks.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: buildLessonBlock(
                        b,
                        onOpenMiniSim: () =>
                            context.go('/book/lesson/simulation'),
                        onOpenQuiz: () => context.go('/book/quiz'),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.borderRadiusMd,
                      side: BorderSide(color: AppColors.primary),
                    ),
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.storefront_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'Применить к моему предприятию',
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Подставить показатели вашей пекарни в интерактивный расчёт и оценить структуру затрат текущего месяца.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: const Text('Рассчитать на данных пекарни'),
                              onPressed: () {
                                context
                                    .read<BookProgressCubit>()
                                    .markLessonRead(_lesson.id);
                                context.go('/book/lesson/simulation');
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

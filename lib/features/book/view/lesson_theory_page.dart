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
  final String? lessonId;

  const LessonTheoryPage({super.key, this.lesson, this.lessonId});

  @override
  State<LessonTheoryPage> createState() => _LessonTheoryPageState();
}

class _LessonTheoryPageState extends State<LessonTheoryPage> {
  late final Lesson _lesson;
  int _selectedTabIndex = 0;

  List<LessonBlock> get _displayedBlocks {
    if (_selectedTabIndex == 1) {
      return _lesson.blocks.whereType<FormulaBlock>().toList();
    } else if (_selectedTabIndex == 2) {
      return _lesson.blocks
          .where((b) => b is ExampleBlock || b is WhyBlock)
          .toList();
    }
    return _lesson.blocks;
  }

  @override
  void initState() {
    super.initState();
    _lesson = widget.lesson ?? getLessonById(widget.lessonId) ?? kSampleLesson;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BookProgressCubit>().addRecent(_lesson.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sectionNum = _lesson.number.contains('.')
        ? _lesson.number.split('.').first
        : '6';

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
              'Экономическая книга · Раздел $sectionNum',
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
            BlocBuilder<BookProgressCubit, BookProgress>(
              builder: (context, progress) {
                final isRead = progress.isLessonRead(_lesson.id);
                final val = isRead ? 1.0 : ((_selectedTabIndex + 1) / 3 * 0.85);
                return LinearProgressIndicator(
                  value: val,
                  backgroundColor: AppColors.surfaceMuted,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                  minHeight: 3,
                );
              },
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
                    onPressed: () {
                      final simBlock = _lesson.blocks
                          .whereType<MiniSimBlock>()
                          .firstOrNull;
                      if (simBlock != null) {
                        context.go(
                          '/book/lesson/simulation?id=${simBlock.miniSimId}',
                        );
                      } else {
                        context.go('/book/lesson/simulation');
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.quiz_outlined, size: 16),
                    label: const Text('Тест'),
                    onPressed: () {
                      final qBlock = _lesson.blocks
                          .whereType<QuizBlock>()
                          .firstOrNull;
                      if (qBlock != null) {
                        context.go('/book/quiz?id=${qBlock.quizId}');
                      } else {
                        context.go('/book/quiz');
                      }
                    },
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
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: AppSpacing.borderRadiusSm,
                                ),
                                child: Text(
                                  'Урок ${_lesson.number}',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.schedule_rounded,
                                    size: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_lesson.minutes} мин',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              if (_lesson.isMvp)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: AppSpacing.borderRadiusSm,
                                    border: Border.all(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'Базовый курс',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _lesson.heroTitle,
                            style: AppTextStyles.titleLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _lesson.goal,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._displayedBlocks.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: buildLessonBlock(
                        b,
                        onOpenMiniSim: () {
                          if (b is MiniSimBlock) {
                            context.go(
                              '/book/lesson/simulation?id=${b.miniSimId}',
                            );
                          } else {
                            context.go('/book/lesson/simulation');
                          }
                        },
                        onOpenQuiz: () {
                          if (b is QuizBlock) {
                            context.go('/book/quiz?id=${b.quizId}');
                          } else {
                            context.go('/book/quiz');
                          }
                        },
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
                            _lesson.applyAction ??
                                'Подставить показатели вашей пекарни в интерактивный расчёт.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: Text(
                                _lesson.applyAction ??
                                    'Рассчитать на данных пекарни',
                              ),
                              onPressed: () {
                                context
                                    .read<BookProgressCubit>()
                                    .markLessonRead(_lesson.id);
                                final simBlock = _lesson.blocks
                                    .whereType<MiniSimBlock>()
                                    .firstOrNull;
                                if (simBlock != null) {
                                  context.go(
                                    '/book/lesson/simulation?id=${simBlock.miniSimId}&fromEnterprise=true',
                                  );
                                } else if (_lesson.applyRoute != null) {
                                  context.go(_lesson.applyRoute!);
                                } else {
                                  context.go(
                                    '/book/lesson/simulation?fromEnterprise=true',
                                  );
                                }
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

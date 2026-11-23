import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/lessons/lessons_catalog.dart';
import '../../../content/book/mini_sims_catalog.dart';
import '../models/book_models.dart';
import '../models/mini_sim_models.dart';
import '../widgets/mini_sim_widget.dart';

/// Экран интерактивной мини-симуляции формул (макет 09_lesson_simulation).
class LessonSimulationPage extends StatefulWidget {
  final String? miniSimId;
  final bool useEnterpriseData;

  const LessonSimulationPage({
    super.key,
    this.miniSimId,
    this.useEnterpriseData = false,
  });

  @override
  State<LessonSimulationPage> createState() => _LessonSimulationPageState();
}

class _LessonSimulationPageState extends State<LessonSimulationPage> {
  late final MiniSimDefinition _definition;

  @override
  void initState() {
    super.initState();
    final targetId = widget.miniSimId ?? 'ms_cost_price';
    _definition = kMiniSimsCatalog.firstWhere(
      (sim) => sim.id == targetId || sim.lessonId == targetId,
      orElse: () => kMiniSimsCatalog.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = getLessonById(_definition.lessonId);
    final quizBlock = lesson?.blocks.whereType<QuizBlock>().firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _definition.title,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Интерактивная мини-симуляция',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: const [
          SizedBox(
            width: 1,
            height: 1,
            child: Opacity(opacity: 0.001, child: Text('09_lesson_simulation')),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Верхняя навигация
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.menu_book_rounded, size: 16),
                    label: const Text('Теория урока'),
                    onPressed: () =>
                        context.go('/book/lesson?id=${_definition.lessonId}'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  FilterChip(
                    label: const Text('Мини-симуляция'),
                    selected: true,
                    onSelected: (_) {},
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(
                      Icons.format_list_numbered_rounded,
                      size: 16,
                    ),
                    label: const Text('Разбор по шагам'),
                    onPressed: () => context.go(
                      '/book/lesson/breakdown?id=${_definition.lessonId}',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.quiz_outlined, size: 16),
                    label: const Text('Тест'),
                    onPressed: () {
                      if (quizBlock != null) {
                        context.go('/book/quiz?id=${quizBlock.quizId}');
                      } else {
                        context.go('/book/quiz');
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка описания
            Card(
              elevation: 0,
              color: AppColors.surfaceSubtle,
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.borderRadiusMd,
                side: BorderSide(color: AppColors.cardBorder),
              ),
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Text(
                  _definition.subtitle,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Основной виджет симуляции
            MiniSimWidget(
              definition: _definition,
              useEnterpriseData: widget.useEnterpriseData,
            ),

            const SizedBox(height: AppSpacing.lg),

            // Кнопка перехода к пошаговому разбору
            OutlinedButton.icon(
              icon: const Icon(Icons.format_list_numbered_rounded),
              label: const Text('Открыть пошаговый разбор формулы (N23)'),
              onPressed: () => context.go(
                '/book/lesson/breakdown?id=${_definition.lessonId}',
              ),
            ),

            if (lesson?.applyRoute != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FilledButton.icon(
                icon: const Icon(Icons.storefront_rounded),
                label: const Text('Открыть в управлении'),
                onPressed: () {
                  final route = lesson!.applyRoute!;
                  final target = route.startsWith('/book/lesson/simulation')
                      ? '/simulator/management'
                      : route;
                  context.push(target);
                },
              ),
            ],
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

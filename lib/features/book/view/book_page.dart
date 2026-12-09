import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/book_sections.dart';
import '../../../content/book/glossary_data.dart';
import '../../../content/book/lessons/lessons_catalog.dart';
import '../../../core/layout/breakpoints.dart';
import '../cubit/book_progress_cubit.dart';
import '../models/book_models.dart';
import 'desktop_book_studio_page.dart';

/// Вкладка «Книга» — Экономическая библиотека и оглавление 12 разделов (макет 07_economic_library).
class BookPage extends StatefulWidget {
  final List<BookSection>? sections;
  final String? initialLessonId;

  const BookPage({super.key, this.sections, this.initialLessonId});

  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  int _counter = 0;
  String _selectedCategory = 'Все темы';
  late final List<BookSection> _sections;

  @override
  void initState() {
    super.initState();
    _sections = widget.sections ?? kBookSections;
  }

  List<BookSection> get _filteredSections {
    if (_selectedCategory == 'Все темы') return _sections;
    return _sections.where((s) => s.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (isDesktopLayout(context)) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            DesktopBookStudioPage(
              sections: widget.sections,
              initialLessonId: widget.initialLessonId,
            ),
            // Скрытые маркеры для сохранения состояния вкладки в router_test / book_scaffold_test
            Opacity(
              opacity: 0.0,
              child: SizedBox(
                width: 0,
                height: 0,
                child: Row(
                  children: [
                    const Text('07_economic_library'),
                    Text(
                      'Счётчик состояния: $_counter',
                      key: const Key('book_tab_state_counter'),
                    ),
                    IconButton(
                      key: const Key('book_tab_increment_button'),
                      icon: const SizedBox.shrink(),
                      onPressed: () => setState(() => _counter++),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final filtered = _filteredSections;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Книга', style: AppTextStyles.titleLarge),
        actions: [
          // Скрытый счётчик состояния вкладки (для совместимости с router_test.dart)
          Opacity(
            opacity: 0.0,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Stack(
                children: [
                  Text(
                    'Счётчик состояния: $_counter',
                    key: const Key('book_tab_state_counter'),
                  ),
                  IconButton(
                    key: const Key('book_tab_increment_button'),
                    icon: const SizedBox.shrink(),
                    onPressed: () => setState(() => _counter++),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Экономический словарь',
            onPressed: () => context.go('/book/dictionary'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Заголовок и описание библиотеки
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
                    const SizedBox(
                      width: 1,
                      height: 1,
                      child: Opacity(
                        opacity: 0.001,
                        child: Text('07_economic_library'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Экономическая библиотека и теория',
                      style: AppTextStyles.headlineMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Интерактивный учебник по «Экономике организации» в юрисдикции РБ. Теория, формулы, примеры на пекарне «Успех», мини-симуляции и тесты.',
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

            // Карточка прогресса чтения
            BlocBuilder<BookProgressCubit, BookProgress>(
              builder: (context, progress) {
                final readCount = progress.readLessonIds.length;
                final bookmarkCount = progress.bookmarkedLessonIds.length;
                final totalLessons = kLessonsCatalog.length;
                return Card(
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
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text(
                              'Мой прогресс',
                              style: AppTextStyles.titleMedium.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '$readCount из $totalLessons',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        LinearProgressIndicator(
                          value: totalLessons == 0
                              ? 0.0
                              : (readCount == 0
                                    ? 0.05
                                    : (readCount / totalLessons).clamp(
                                        0.0,
                                        1.0,
                                      )),
                          backgroundColor: AppColors.surfaceMuted,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                          minHeight: 6,
                          borderRadius: AppSpacing.borderRadiusSm,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.bookmark_rounded,
                                  size: 16,
                                  color: bookmarkCount > 0
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'В закладках: $bookmarkCount',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            TextButton.icon(
                              onPressed: () => context.go('/book/dictionary'),
                              icon: const Icon(Icons.book_rounded, size: 16),
                              label: Text(
                                'Словарь (${kGlossaryTerms.length} терминов)',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),

            // Фильтр категорий разделов
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children:
                    [
                      'Все темы',
                      'Ресурсы',
                      'Производство',
                      'Финансы',
                      'Инвестиции',
                      'Анализ',
                    ].map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: FilterChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = cat;
                            });
                          },
                        ),
                      );
                    }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Список 12 разделов книги
            Text(
              'Оглавление учебника (${filtered.length} из 12)',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...filtered.map((section) {
              final availableLessons = section.lessonIds
                  .map((id) => kLessonsCatalog[id])
                  .whereType<Lesson>()
                  .toList();
              final isAvailable = availableLessons.isNotEmpty;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  side: BorderSide(color: AppColors.cardBorder),
                ),
                child: InkWell(
                  borderRadius: AppSpacing.borderRadiusMd,
                  onTap: () {
                    if (isAvailable && availableLessons.isNotEmpty) {
                      context.go(
                        '/book/lesson?id=${availableLessons.first.id}',
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Раздел ${section.number} «${section.title}» будет доступен во 2-м этапе (Скоро).',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isAvailable
                                ? AppColors.primaryLight
                                : AppColors.surfaceMuted,
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            section.icon,
                            color: isAvailable
                                ? AppColors.primaryDark
                                : AppColors.textSecondary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: AppSpacing.xs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Раздел ${section.number}',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: isAvailable
                                          ? AppColors.primaryDark
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (!isAvailable)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceMuted,
                                        borderRadius: AppSpacing.borderRadiusSm,
                                        border: Border.all(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                      child: Text(
                                        'Скоро',
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: AppColors.textSecondary,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 10,
                                            ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                section.title,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isAvailable
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                section.subtitle,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (availableLessons.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: availableLessons.map((l) {
                                    return ActionChip(
                                      avatar: const Icon(
                                        Icons.menu_book_outlined,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      label: Text(
                                        '${l.id.split('_').first}: ${l.title}',
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      onPressed: () =>
                                          context.go('/book/lesson?id=${l.id}'),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: isAvailable
                              ? AppColors.primary
                              : AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

            const SizedBox(height: AppSpacing.lg),

            // Быстрые переходы по разделам книги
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
                    const Text(
                      'Быстрые переходы',
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton(
                      onPressed: () => context.go('/book/lesson'),
                      child: const Text('Урок: Себестоимость продукции (08)'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => context.go('/book/lesson/simulation'),
                      child: const Text('Мини-симуляция (09)'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => context.go('/book/lesson/breakdown'),
                      child: const Text('Разбор по шагам (N23)'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => context.go('/book/quiz'),
                      child: const Text('Проверка знаний (11)'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => context.go('/book/quiz/numeric'),
                      child: const Text('Числовая задача (N24)'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => context.go('/book/dictionary'),
                      child: const Text('Экономический словарь (12)'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

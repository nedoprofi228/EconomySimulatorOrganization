import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/book_sections.dart';
import '../../../content/book/lessons/lessons_catalog.dart';
import '../cubit/book_progress_cubit.dart';
import '../models/book_models.dart';

/// Вкладка «Книга» — Экономическая библиотека и оглавление 12 разделов (макет 07_economic_library).
class BookPage extends StatefulWidget {
  final List<BookSection>? sections;

  const BookPage({super.key, this.sections});

  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  int _counter = 0;
  String _selectedCategory = 'Все темы';
  late final List<BookSection> _sections;

  // MVP-уроки определены в docs/BOOK.md §3 (L01..L09). Разделы без MVP помечаются «Скоро».
  static const Set<String> _mvpSectionIds = {
    'sec_02', // L04
    'sec_03', // L05
    'sec_04', // L06
    'sec_06', // L01
    'sec_07', // L03
    'sec_08', // L07, L02
    'sec_09', // L08
    'sec_10', // L09
  };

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
    final filtered = _filteredSections;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Книга', style: AppTextStyles.titleLarge),
        actions: [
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        '07_economic_library',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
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

            // Сохранение счётчика состояния вкладки (для совместимости с router_test.dart)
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
                      'Состояние вкладки',
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Счётчик состояния: $_counter',
                      key: const Key('book_tab_state_counter'),
                      style: AppTextStyles.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      key: const Key('book_tab_increment_button'),
                      onPressed: () => setState(() => _counter++),
                      child: const Text('Увеличить счётчик'),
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
                              '$readCount из 12',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        LinearProgressIndicator(
                          value: readCount == 0
                              ? 0.05
                              : (readCount / 9).clamp(0.0, 1.0),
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
                              label: const Text('Словарь (39 терминов)'),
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
              final isMvp = _mvpSectionIds.contains(section.id);
              final mvpLessons = section.lessonIds
                  .map((id) => kLessonsCatalog[id])
                  .whereType<Lesson>()
                  .toList();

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
                    if (isMvp && mvpLessons.isNotEmpty) {
                      context.go('/book/lesson?id=${mvpLessons.first.id}');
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
                            color: isMvp
                                ? AppColors.primaryLight
                                : AppColors.surfaceMuted,
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            section.icon,
                            color: isMvp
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
                                      color: isMvp
                                          ? AppColors.primaryDark
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (!isMvp)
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
                                  color: isMvp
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
                              if (mvpLessons.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: mvpLessons.map((l) {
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
                          color: isMvp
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

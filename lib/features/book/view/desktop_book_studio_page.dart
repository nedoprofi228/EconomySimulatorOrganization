import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/book_sections.dart';
import '../../../content/book/glossary_data.dart';
import '../../../content/book/lessons/lessons_catalog.dart';
import '../../../content/book/mini_sims_catalog.dart';
import '../../../content/book/quizzes_catalog.dart';
import '../cubit/book_progress_cubit.dart';
import '../models/book_models.dart';
import '../models/mini_sim_models.dart';
import '../models/quiz_models.dart';
import '../widgets/block_renderers.dart';
import '../widgets/mini_sim_widget.dart';
import 'economic_dictionary_page.dart';
import 'knowledge_quiz_page.dart';

/// 3-панельная десктопная учебная студия «Экономическая книга»
/// (`mockups_desktop/desktop_05_textbook.jpg`).
///
/// - Панель 1 (`240px`): поиск, прогресс чтения, дерево 12 разделов и кнопка словаря.
/// - Панель 2 (`~44%`): ридер выбранного урока (теория, формулы LaTeX, пример, разбор, выводы).
/// - Панель 3 (`~36%`): закреплённая живая мини-симуляция [MiniSimWidget] (или термины урока),
///   модальный тест и переход к применению в управлении.
class DesktopBookStudioPage extends StatefulWidget {
  final List<BookSection>? sections;
  final String? initialLessonId;

  const DesktopBookStudioPage({super.key, this.sections, this.initialLessonId});

  @override
  State<DesktopBookStudioPage> createState() => _DesktopBookStudioPageState();
}

class _DesktopBookStudioPageState extends State<DesktopBookStudioPage> {
  final TextEditingController _searchController = TextEditingController();
  late final List<BookSection> _sections;
  late Lesson _selectedLesson;
  final Set<String> _expandedSectionIds = {};
  String _searchQuery = '';
  int _readerTabIndex = 0; // 0: Весь урок, 1: Формулы и пример, 2: Выводы
  bool _dictionaryMode = false;
  bool _useEnterpriseData = false;

  @override
  void initState() {
    super.initState();
    _sections = widget.sections ?? kBookSections;
    _selectedLesson =
        getLessonById(widget.initialLessonId ?? 'L02_break_even') ??
        kAllLessons.first;
    _expandedSectionIds.add(_selectedLesson.sectionId);
  }

  @override
  void didUpdateWidget(covariant DesktopBookStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialLessonId != oldWidget.initialLessonId &&
        widget.initialLessonId != null) {
      final target = getLessonById(widget.initialLessonId);
      if (target != null && target.id != _selectedLesson.id) {
        _selectedLesson = target;
        _dictionaryMode = false;
        _readerTabIndex = 0;
        _expandedSectionIds.add(target.sectionId);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectLesson(Lesson lesson) {
    setState(() {
      _selectedLesson = lesson;
      _dictionaryMode = false;
      _readerTabIndex = 0;
      _expandedSectionIds.add(lesson.sectionId);
    });
    try {
      context.read<BookProgressCubit>().addRecent(lesson.id);
    } catch (_) {}
  }

  BookSection _sectionForLesson(Lesson lesson) {
    return _sections.firstWhere(
      (s) => s.id == lesson.sectionId || s.lessonIds.contains(lesson.id),
      orElse: () => _sections.first,
    );
  }

  List<Lesson> _lessonsForSection(BookSection section) {
    return section.lessonIds
        .map(getLessonById)
        .whereType<Lesson>()
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const Key('desktop_book_studio'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Панель 1 (240px): поиск, прогресс, дерево 12 разделов, словарь
        SizedBox(width: 240, child: _buildNavigationPane(context)),
        const VerticalDivider(width: 1),

        // Центральная + правая область: либо словарь, либо 2 колонки (Ридер + Мини-сим)
        Expanded(
          child: _dictionaryMode
              ? _buildDictionaryWorkspace(context)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Панель 2 (~44%): ридер урока
                    Expanded(flex: 44, child: _buildReaderPane(context)),
                    const VerticalDivider(width: 1),

                    // Панель 3 (~36%): закреплённая мини-симуляция + квиз + применить
                    Expanded(flex: 36, child: _buildInteractivePane(context)),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildNavigationPane(BuildContext context) {
    final query = _searchQuery.trim().toLowerCase();
    final filteredSections = _sections.where((section) {
      if (query.isEmpty) return true;
      if (section.title.toLowerCase().contains(query)) return true;
      return _lessonsForSection(section).any(
        (l) =>
            l.title.toLowerCase().contains(query) ||
            l.number.toLowerCase().contains(query),
      );
    }).toList();

    return Container(
      key: const Key('desktop_book_nav_pane'),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('book_desktop_search'),
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Поиск темы или термина...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 8,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceSubtle,
                    border: const OutlineInputBorder(
                      borderRadius: AppSpacing.borderRadiusSm,
                      borderSide: BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: AppSpacing.borderRadiusSm,
                      borderSide: BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Прогресс чтения
                BlocBuilder<BookProgressCubit, BookProgress>(
                  builder: (context, progress) {
                    final readCount = progress.readLessonIds.length;
                    final totalLessons = kLessonsCatalog.length;
                    final pct = totalLessons > 0
                        ? (readCount / totalLessons).clamp(0.0, 1.0)
                        : 0.0;
                    return Container(
                      key: const Key('book_desktop_progress'),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: AppSpacing.borderRadiusSm,
                        border: Border.all(color: AppColors.primaryLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Изучено: $readCount из $totalLessons уроков',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: pct,
                            minHeight: 5,
                            backgroundColor: AppColors.surfaceMuted,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                            borderRadius: AppSpacing.borderRadiusPill,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Экономическая библиотека и теория',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Единственный ListView на странице: дерево 12 разделов
          Expanded(
            child: BlocBuilder<BookProgressCubit, BookProgress>(
              builder: (context, progress) {
                if (filteredSections.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        'Темы не найдены',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  key: const Key('book_desktop_sections_list'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  itemCount: filteredSections.length,
                  itemBuilder: (context, index) {
                    final section = filteredSections[index];
                    final lessons = _lessonsForSection(section);
                    final isExpanded =
                        query.isNotEmpty ||
                        _expandedSectionIds.contains(section.id);

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.borderRadiusSm,
                        side: BorderSide(
                          color: isExpanded
                              ? AppColors.primaryLight
                              : AppColors.borderSubtle,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            key: Key('book_section_${section.id}'),
                            borderRadius: AppSpacing.borderRadiusSm,
                            onTap: () {
                              setState(() {
                                if (_expandedSectionIds.contains(section.id)) {
                                  _expandedSectionIds.remove(section.id);
                                } else {
                                  _expandedSectionIds.add(section.id);
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isExpanded
                                        ? Icons.expand_more_rounded
                                        : Icons.chevron_right_rounded,
                                    size: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Раздел ${section.number}',
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                                color: AppColors.textMuted,
                                              ),
                                        ),
                                        Text(
                                          section.title,
                                          style: AppTextStyles.labelMedium
                                              .copyWith(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isExpanded && lessons.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                left: AppSpacing.sm,
                                right: AppSpacing.xs,
                                bottom: AppSpacing.xs,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final l in lessons)
                                    _buildLessonNavItem(l, progress),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Кнопка словаря терминов (91)
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: OutlinedButton.icon(
              key: const Key('book_desktop_dictionary_btn'),
              onPressed: () =>
                  setState(() => _dictionaryMode = !_dictionaryMode),
              icon: Icon(
                _dictionaryMode
                    ? Icons.menu_book_rounded
                    : Icons.library_books_outlined,
                size: 16,
              ),
              label: Text(
                _dictionaryMode
                    ? 'Вернуться к урокам'
                    : 'Словарь терминов (${kGlossaryTerms.length})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonNavItem(Lesson lesson, BookProgress progress) {
    final isSelected = !_dictionaryMode && _selectedLesson.id == lesson.id;
    final isRead = progress.isLessonRead(lesson.id);

    return InkWell(
      key: Key('book_lesson_nav_${lesson.id}'),
      borderRadius: AppSpacing.borderRadiusSm,
      onTap: () => _selectLesson(lesson),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : Colors.transparent,
          borderRadius: AppSpacing.borderRadiusSm,
        ),
        child: Row(
          children: [
            Icon(
              isRead
                  ? Icons.check_circle_rounded
                  : (isSelected ? Icons.circle : Icons.circle_outlined),
              size: 12,
              color: isSelected || isRead
                  ? AppColors.primaryDark
                  : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                lesson.id.startsWith('L')
                    ? '${lesson.number} (${lesson.id.split('_').first}) ${lesson.title}'
                    : '${lesson.number} ${lesson.title}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isSelected
                      ? AppColors.primaryDark
                      : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDictionaryWorkspace(BuildContext context) {
    return Column(
      key: const Key('desktop_book_dictionary_workspace'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.menu_book_rounded,
                color: AppColors.primaryDark,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Экономический словарь · ${kGlossaryTerms.length} терминов',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _dictionaryMode = false),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('К чтению урока'),
              ),
            ],
          ),
        ),
        Expanded(
          child: EconomicDictionaryPage(
            embedded: true,
            onLessonSelected: (lessonId) {
              final target = getLessonById(lessonId);
              if (target != null) {
                _selectLesson(target);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReaderPane(BuildContext context) {
    final section = _sectionForLesson(_selectedLesson);
    final allTheoryBlocks = _selectedLesson.blocks
        .where((b) => b is! MiniSimBlock && b is! QuizBlock)
        .toList(growable: false);

    final displayedBlocks = switch (_readerTabIndex) {
      1 =>
        allTheoryBlocks
            .where(
              (b) => b is FormulaBlock || b is ExampleBlock || b is WhyBlock,
            )
            .toList(growable: false),
      2 =>
        allTheoryBlocks
            .where((b) => b is MistakesBlock || b is AdviceBlock)
            .toList(growable: false),
      _ => allTheoryBlocks,
    };
    final effectiveBlocks = displayedBlocks.isNotEmpty
        ? displayedBlocks
        : allTheoryBlocks;

    return Container(
      key: const Key('desktop_book_reader_pane'),
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Заголовок урока в центральной панели
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            color: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BlocBuilder<BookProgressCubit, BookProgress>(
                  builder: (context, progress) {
                    final isBookmarked = progress.isLessonBookmarked(
                      _selectedLesson.id,
                    );
                    final isRead = progress.isLessonRead(_selectedLesson.id);
                    return Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Раздел ${section.number} · ${section.title}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('book_desktop_mark_read_btn'),
                          onPressed: () {
                            try {
                              context.read<BookProgressCubit>().markLessonRead(
                                _selectedLesson.id,
                              );
                            } catch (_) {}
                          },
                          icon: Icon(
                            isRead
                                ? Icons.check_circle_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 16,
                            color: isRead
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          label: Text(
                            isRead ? 'Изучен' : 'Отметить изученным',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: isRead
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: isBookmarked
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                          tooltip: isBookmarked
                              ? 'Убрать из закладок'
                              : 'В закладки',
                          onPressed: () {
                            try {
                              context.read<BookProgressCubit>().toggleBookmark(
                                _selectedLesson.id,
                              );
                            } catch (_) {}
                          },
                        ),
                      ],
                    );
                  },
                ),
                Text(
                  'Урок ${_selectedLesson.number} · ${_selectedLesson.title}',
                  style: AppTextStyles.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedLesson.goal,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    ChoiceChip(
                      label: const Text('Весь урок'),
                      selected: _readerTabIndex == 0,
                      onSelected: (_) => setState(() => _readerTabIndex = 0),
                    ),
                    ChoiceChip(
                      label: const Text('Разбор по шагам'),
                      selected: _readerTabIndex == 1,
                      onSelected: (_) => setState(() => _readerTabIndex = 1),
                    ),
                    ChoiceChip(
                      label: const Text('Выводы и ошибки'),
                      selected: _readerTabIndex == 2,
                      onSelected: (_) => setState(() => _readerTabIndex = 2),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Текст урока + формулы (SingleChildScrollView, НЕ ListView)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final block in effectiveBlocks) ...[
                    buildLessonBlock(block),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractivePane(BuildContext context) {
    final miniSimBlock = _selectedLesson.blocks
        .whereType<MiniSimBlock>()
        .firstOrNull;
    final MiniSimDefinition? miniSim = miniSimBlock != null
        ? kMiniSimsCatalog
              .where(
                (s) =>
                    s.id == miniSimBlock.miniSimId ||
                    s.lessonId == _selectedLesson.id,
              )
              .firstOrNull
        : kMiniSimsCatalog
              .where((s) => s.lessonId == _selectedLesson.id)
              .firstOrNull;

    final quizBlock = _selectedLesson.blocks.whereType<QuizBlock>().firstOrNull;
    final QuizDefinition? quiz = quizBlock != null
        ? kQuizzesCatalog
              .where(
                (q) =>
                    q.id == quizBlock.quizId ||
                    q.lessonId == _selectedLesson.id,
              )
              .firstOrNull
        : kQuizzesCatalog
              .where((q) => q.lessonId == _selectedLesson.id)
              .firstOrNull;

    final relatedTerms = kGlossaryTerms
        .where(
          (t) =>
              _selectedLesson.glossaryTermIds.contains(t.id) ||
              t.lessonId == _selectedLesson.id,
        )
        .toList(growable: false);

    return Container(
      key: const Key('desktop_book_practice_pane'),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Верхний заголовок панели
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    miniSim != null
                        ? 'Интерактивная модель'
                        : 'Термины этого урока',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: AppSpacing.borderRadiusPill,
                  ),
                  child: Text(
                    miniSim != null
                        ? 'Живой расчёт'
                        : '${relatedTerms.length} терм.',
                    style: AppTextStyles.badge,
                  ),
                ),
              ],
            ),
          ),

          if (miniSim != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Данные моей пекарни «Успех»',
                      style: AppTextStyles.labelMedium,
                    ),
                  ),
                  Switch(
                    key: const Key('book_use_enterprise_switch'),
                    value: _useEnterpriseData,
                    onChanged: (v) => setState(() => _useEnterpriseData = v),
                  ),
                ],
              ),
            ),

          const Divider(height: AppSpacing.sm),

          // Закреплённая прокручиваемая мини-симуляция или термины
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: miniSim != null
                  ? MiniSimWidget(
                      key: ValueKey('${miniSim.id}_$_useEnterpriseData'),
                      definition: miniSim,
                      useEnterpriseData: _useEnterpriseData,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (relatedTerms.isEmpty)
                          Text(
                            'Для данного урока предусмотрена проверка знаний по теории.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          )
                        else
                          for (final t in relatedTerms)
                            Card(
                              elevation: 0,
                              margin: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              color: AppColors.surfaceSubtle,
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.borderRadiusMd,
                                side: BorderSide(color: AppColors.borderSubtle),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.term,
                                      style: AppTextStyles.titleSmall.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      t.definition,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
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

          // Кнопки действия внизу
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  key: const Key('book_desktop_quiz_btn'),
                  onPressed: quiz == null
                      ? null
                      : () => _openQuizDialog(context, quiz),
                  icon: const Icon(Icons.quiz_outlined, size: 18),
                  label: Text(
                    quiz != null
                        ? 'Пройти тест урока (${quiz.choiceQuestions.length} вопр.) →'
                        : 'Тест урока скоро появится',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  key: const Key('book_desktop_apply_btn'),
                  onPressed: () {
                    final target = _selectedLesson.applyRoute;
                    final route =
                        (target != null && !target.startsWith('/book'))
                        ? target
                        : AppRoutePaths.management;
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.go(route);
                    }
                  },
                  child: const Text('Применить в управлении'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openQuizDialog(BuildContext context, QuizDefinition quiz) {
    final screen = MediaQuery.sizeOf(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        key: const Key('book_desktop_quiz_dialog'),
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusLg,
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 680,
            maxHeight: math.min(screen.height * 0.88, 760.0),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    bottom: BorderSide(color: AppColors.cardBorder),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.quiz_outlined,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        quiz.title,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('book_quiz_dialog_close_btn'),
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: KnowledgeQuizPage(quizId: quiz.id, embedded: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

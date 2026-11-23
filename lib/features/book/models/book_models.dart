import 'package:flutter/material.dart';

/// Раздел экономической книги (§2, §3 docs/BOOK.md).
class BookSection {
  final String id;
  final int number;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> lessonIds;
  final String category;

  const BookSection({
    required this.id,
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.lessonIds,
    this.category = 'Все темы',
  });
}

/// Урок экономической книги (§2 docs/BOOK.md).
class Lesson {
  final String id;
  final String sectionId;
  final String number;
  final String title;
  final String heroTitle;
  final String goal;
  final int minutes;
  final bool isMvp;
  final List<LessonBlock> blocks;
  final List<String> glossaryTermIds;
  final List<String> relatedLessonIds;
  final List<String> relatedEventIds;
  final String? applyAction;
  final String? applyRoute;

  const Lesson({
    required this.id,
    required this.sectionId,
    required this.number,
    required this.title,
    required this.heroTitle,
    required this.goal,
    required this.minutes,
    required this.isMvp,
    required this.blocks,
    this.glossaryTermIds = const [],
    this.relatedLessonIds = const [],
    this.relatedEventIds = const [],
    this.applyAction,
    this.applyRoute,
  });
}

/// Базовый блок содержания урока (sealed class).
sealed class LessonBlock {
  const LessonBlock();
}

/// Текстовый блок (содержит разметку markdown).
class TextBlock extends LessonBlock {
  final String markdown;

  const TextBlock({required this.markdown});
}

/// Блок определения термина («Что это такое?»).
class DefinitionBlock extends LessonBlock {
  final String term;
  final String text;

  const DefinitionBlock({required this.term, required this.text});
}

/// Переменная в формуле (обозначение, значение, единица измерения).
class FormulaVariable {
  final String symbol;
  final String meaning;
  final String? unit;

  const FormulaVariable({
    required this.symbol,
    required this.meaning,
    this.unit,
  });
}

/// Блок формулы с LaTeX-нотацией для flutter_math_fork и описанием переменных.
class FormulaBlock extends LessonBlock {
  final String formulaId;
  final String title;
  final String tex;
  final List<FormulaVariable> variables;
  final List<String> conditions;

  const FormulaBlock({
    required this.formulaId,
    this.title = 'Формула расчёта',
    required this.tex,
    required this.variables,
    this.conditions = const [],
  });
}

/// Шаг в решении практического примера.
class ExampleStep {
  final String text;
  final String? tex;

  const ExampleStep({required this.text, this.tex});
}

/// Блок практического числового примера на пекарне.
class ExampleBlock extends LessonBlock {
  final String title;
  final List<String> given;
  final List<ExampleStep> steps;
  final String answer;
  final String? calculationBox;

  const ExampleBlock({
    this.title = 'Пример на пекарне',
    required this.given,
    required this.steps,
    required this.answer,
    this.calculationBox,
  });
}

/// Блок мини-симуляции («Интерактивный расчёт»).
class MiniSimBlock extends LessonBlock {
  final String miniSimId;
  final String title;

  const MiniSimBlock({
    required this.miniSimId,
    this.title = 'Интерактивная мини-симуляция',
  });
}

/// Блок «Почему так происходит?» (механизм экономической причинности).
class WhyBlock extends LessonBlock {
  final String title;
  final String markdown;

  const WhyBlock({
    this.title = 'Почему так происходит?',
    required this.markdown,
  });
}

/// Блок типичных ошибок и граничных случаев.
class MistakesBlock extends LessonBlock {
  final String title;
  final List<String> items;

  const MistakesBlock({this.title = 'Типичные ошибки', required this.items});
}

/// Блок практических выводов.
class AdviceBlock extends LessonBlock {
  final String title;
  final List<String> items;

  const AdviceBlock({this.title = 'Вывод', required this.items});
}

/// Блок интерактивного теста / проверки знаний.
class QuizBlock extends LessonBlock {
  final String quizId;
  final String title;

  const QuizBlock({required this.quizId, this.title = 'Проверка знаний'});
}

/// Термин экономического словаря (§5 docs/BOOK.md).
class GlossaryTerm {
  final String id;
  final String term;
  final String definition;
  final String? lessonId;
  final List<String> formulaIds;
  final String category;

  const GlossaryTerm({
    required this.id,
    required this.term,
    required this.definition,
    this.lessonId,
    this.formulaIds = const [],
    this.category = 'Все темы',
  });

  /// Первая буква термина для алфавитной группировки (А, Б, В, ...).
  String get firstLetter => term.isNotEmpty ? term[0].toUpperCase() : '';
}

/// Прогресс изучения экономической книги.
class BookProgress {
  final Set<String> readLessonIds;
  final Set<String> bookmarkedLessonIds;
  final List<String> recentLessonIds;
  final Map<String, int> quizScores;
  final Set<String> mistakeTopics;

  const BookProgress({
    this.readLessonIds = const {},
    this.bookmarkedLessonIds = const {},
    this.recentLessonIds = const [],
    this.quizScores = const {},
    this.mistakeTopics = const {},
  });

  bool isLessonRead(String lessonId) => readLessonIds.contains(lessonId);
  bool isLessonBookmarked(String lessonId) =>
      bookmarkedLessonIds.contains(lessonId);

  BookProgress copyWith({
    Set<String>? readLessonIds,
    Set<String>? bookmarkedLessonIds,
    List<String>? recentLessonIds,
    Map<String, int>? quizScores,
    Set<String>? mistakeTopics,
  }) {
    return BookProgress(
      readLessonIds: readLessonIds ?? this.readLessonIds,
      bookmarkedLessonIds: bookmarkedLessonIds ?? this.bookmarkedLessonIds,
      recentLessonIds: recentLessonIds ?? this.recentLessonIds,
      quizScores: quizScores ?? this.quizScores,
      mistakeTopics: mistakeTopics ?? this.mistakeTopics,
    );
  }

  Map<String, dynamic> toJson() => {
    'readLessonIds': readLessonIds.toList(),
    'bookmarkedLessonIds': bookmarkedLessonIds.toList(),
    'recentLessonIds': recentLessonIds,
    'quizScores': quizScores,
    'mistakeTopics': mistakeTopics.toList(),
  };

  factory BookProgress.fromJson(Map<String, dynamic> json) {
    return BookProgress(
      readLessonIds:
          (json['readLessonIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
      bookmarkedLessonIds:
          (json['bookmarkedLessonIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
      recentLessonIds:
          (json['recentLessonIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      quizScores:
          (json['quizScores'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ) ??
          const {},
      mistakeTopics:
          (json['mistakeTopics'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
    );
  }
}

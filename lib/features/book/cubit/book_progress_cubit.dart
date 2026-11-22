import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/book_models.dart';

/// Cubit управления прогрессом чтения, закладками и недавними уроками (docs/BOOK.md §2).
class BookProgressCubit extends Cubit<BookProgress> {
  BookProgressCubit([BookProgress? initialProgress])
    : super(initialProgress ?? const BookProgress());

  /// Отметить урок прочитанным.
  void markLessonRead(String lessonId) {
    if (state.isLessonRead(lessonId)) return;
    final updatedRead = Set<String>.from(state.readLessonIds)..add(lessonId);
    emit(state.copyWith(readLessonIds: updatedRead));
  }

  /// Переключить закладку урока.
  void toggleBookmark(String lessonId) {
    final updatedBookmarks = Set<String>.from(state.bookmarkedLessonIds);
    if (updatedBookmarks.contains(lessonId)) {
      updatedBookmarks.remove(lessonId);
    } else {
      updatedBookmarks.add(lessonId);
    }
    emit(state.copyWith(bookmarkedLessonIds: updatedBookmarks));
  }

  /// Добавить урок в список недавних (сохраняется до 5 недавних).
  void addRecent(String lessonId) {
    final updatedRecent = List<String>.from(state.recentLessonIds)
      ..remove(lessonId)
      ..insert(0, lessonId);
    if (updatedRecent.length > 5) {
      updatedRecent.removeRange(5, updatedRecent.length);
    }
    emit(state.copyWith(recentLessonIds: updatedRecent));
  }

  /// Записать результат прохождения теста по уроку.
  void recordQuizScore(String quizId, int score) {
    final updatedScores = Map<String, int>.from(state.quizScores);
    final previous = updatedScores[quizId] ?? 0;
    if (score > previous) {
      updatedScores[quizId] = score;
      emit(state.copyWith(quizScores: updatedScores));
    }
  }
}

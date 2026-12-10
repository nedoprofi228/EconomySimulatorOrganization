import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/storage/save_storage.dart';
import '../models/book_models.dart';

/// Cubit управления прогрессом чтения, закладками и недавними уроками (docs/BOOK.md §2).
class BookProgressCubit extends Cubit<BookProgress> {
  final SaveStorage? _saveStorage;

  BookProgressCubit({BookProgress? initialProgress, SaveStorage? saveStorage})
    : _saveStorage = saveStorage,
      super(initialProgress ?? const BookProgress()) {
    if (_saveStorage != null) {
      _loadProgress();
    }
  }

  Future<void> _loadProgress() async {
    if (_saveStorage == null) return;
    try {
      final json = await _saveStorage.loadBookProgress();
      if (json != null) {
        emit(BookProgress.fromJson(json));
      }
    } catch (_) {}
  }

  void _persist() {
    _saveStorage?.saveBookProgress(state.toJson());
  }

  /// Отметить урок прочитанным.
  void markLessonRead(String lessonId) {
    if (state.isLessonRead(lessonId)) return;
    final updatedRead = Set<String>.from(state.readLessonIds)..add(lessonId);
    emit(state.copyWith(readLessonIds: updatedRead));
    _persist();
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
    _persist();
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
    _persist();
  }

  /// Записать результат прохождения теста по уроку.
  void recordQuizScore(String quizId, int score) {
    final updatedScores = Map<String, int>.from(state.quizScores);
    final previous = updatedScores[quizId] ?? 0;
    if (score > previous) {
      updatedScores[quizId] = score;
      emit(state.copyWith(quizScores: updatedScores));
      _persist();
    }
  }

  /// Зафиксировать ошибку в теме/уроке (BOOK.md §2).
  void recordMistake(String lessonId) {
    final updated = Set<String>.from(state.mistakeTopics)..add(lessonId);
    emit(state.copyWith(mistakeTopics: updated));
    _persist();
  }

  /// Полностью сбросить прогресс изучения книги (уроки, закладки, тесты, ошибки).
  Future<void> resetProgress() async {
    await _saveStorage?.clearBookProgress();
    emit(const BookProgress());
  }
}

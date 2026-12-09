import '../settings/realism_settings.dart';

/// Описание одной проверяемой цели (KPI) учебного кейса (§4).
class CaseGoalDefinition {
  final String id;
  final String title;
  final String targetText;

  const CaseGoalDefinition({
    required this.id,
    required this.title,
    required this.targetText,
  });
}

/// Текущий статус выполнения цели кейса по состоянию предприятия.
class CaseGoalStatus {
  final CaseGoalDefinition definition;
  final bool isAchieved;
  final String currentValueText;
  final double progress;

  const CaseGoalStatus({
    required this.definition,
    required this.isAchieved,
    required this.currentValueText,
    required this.progress,
  });
}

/// Итоговый вердикт прохождения учебного кейса (§2.9).
enum CaseVerdict { inProgress, passed, partial, failed }

/// Описание учебного кейса (§4).
class CaseDefinition {
  final String id;
  final String title;
  final String shortTitle;
  final String difficultyBadge;
  final SimDifficulty defaultDifficulty;
  final int durationMonths;
  final String description;
  final String summaryHint;
  final List<CaseGoalDefinition> goals;

  const CaseDefinition({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.difficultyBadge,
    required this.defaultDifficulty,
    required this.durationMonths,
    required this.description,
    required this.summaryHint,
    required this.goals,
  });
}

/// Результат оценки прогресса и завершения учебного кейса.
class CaseEvaluationResult {
  final CaseDefinition caseDefinition;
  final List<CaseGoalStatus> goals;
  final int elapsedMonths;
  final int totalMonths;
  final bool isTermCompleted;
  final bool isCollapsed;
  final CaseVerdict verdict;

  const CaseEvaluationResult({
    required this.caseDefinition,
    required this.goals,
    required this.elapsedMonths,
    required this.totalMonths,
    required this.isTermCompleted,
    required this.isCollapsed,
    required this.verdict,
  });

  int get achievedCount => goals.where((g) => g.isAchieved).length;
  int get totalCount => goals.length;
  bool get isFinished => isTermCompleted || isCollapsed;
}

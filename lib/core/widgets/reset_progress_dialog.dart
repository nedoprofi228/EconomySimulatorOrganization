import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';
import '../../features/book/cubit/book_progress_cubit.dart';
import '../../features/simulation/bloc/simulation_bloc.dart';

/// Показывает диалог подтверждения удаления одного слота сохранения.
Future<bool> showDeleteSaveDialog(
  BuildContext context, {
  required String title,
  required bool isAutosave,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        isAutosave ? 'Удалить автосохранение?' : 'Удалить сохранение?',
      ),
      content: Text(
        isAutosave
            ? 'Автосохранение «$title» будет удалено. Это действие нельзя отменить.'
            : 'Сохранение «$title» будет удалено без возможности восстановления.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          key: const Key('confirm_delete_save_btn'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Удалить'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Показывает диалог подтверждения полного сброса прогресса.
///
/// Кнопка сброса остаётся неактивной, пока пользователь явно не отметит
/// галочку подтверждения.
Future<bool> showResetProgressDialog(BuildContext context) async {
  var isConfirmed = false;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.danger,
          size: 32,
        ),
        title: const Text('Сбросить весь прогресс?'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Будут безвозвратно удалены:',
                style: AppTextStyles.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const _BulletItem('текущая активная симуляция и история решений'),
              const _BulletItem('все ручные сохранения и автосохранение'),
              const _BulletItem(
                'прогресс книги (прочитанные уроки, закладки, результаты тестов)',
              ),
              const _BulletItem(
                'пользовательские настройки модели (вернутся значения по умолчанию)',
              ),
              const SizedBox(height: AppSpacing.md),
              Material(
                color: AppColors.dangerLight,
                shape: RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusSm,
                  side: BorderSide(
                    color: AppColors.danger.withValues(alpha: 0.35),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  key: const Key('reset_progress_confirm_checkbox'),
                  value: isConfirmed,
                  activeColor: AppColors.danger,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'Подтверждаю, что хочу полностью сбросить прогресс',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.dangerDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onChanged: (val) {
                    setDialogState(() => isConfirmed = val ?? false);
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            key: const Key('reset_progress_confirm_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: isConfirmed ? () => Navigator.of(ctx).pop(true) : null,
            child: const Text('Сбросить прогресс'),
          ),
        ],
      ),
    ),
  );
  return result == true;
}

/// Запрашивает подтверждение и выполняет полный сброс прогресса:
/// очищает [SimulationBloc], [SaveStorage] и [BookProgressCubit] (если подключён).
Future<bool> confirmAndResetAllProgress(
  BuildContext context, {
  bool navigateHome = true,
}) async {
  final confirmed = await showResetProgressDialog(context);
  if (!confirmed || !context.mounted) return false;

  final simBloc = context.read<SimulationBloc>();
  final prevRevision = simBloc.state.revision;
  final doneFuture = simBloc.stream.firstWhere(
    (s) => s.revision > prevRevision,
  );
  simBloc.add(const ProgressResetRequested());
  await doneFuture;

  if (!context.mounted) return true;

  try {
    await context.read<BookProgressCubit>().resetProgress();
  } catch (_) {
    // В изолированных тестах BookProgressCubit может не предоставляться.
  }

  if (!context.mounted) return true;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('Весь прогресс и сохранения сброшены.'),
        duration: Duration(seconds: 3),
      ),
    );

  if (navigateHome) {
    GoRouter.maybeOf(context)?.go(AppRoutePaths.home);
  }
  return true;
}

class _BulletItem extends StatelessWidget {
  final String text;

  const _BulletItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: AppTextStyles.bodyMedium),
          Expanded(child: Text(text, style: AppTextStyles.bodySmall)),
        ],
      ),
    );
  }
}

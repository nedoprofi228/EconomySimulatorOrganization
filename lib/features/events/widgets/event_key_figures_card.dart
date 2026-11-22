import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/section_card.dart';

/// Карточка «Важные цифры» на экране экономического события (макет 04_economic_event).
class EventKeyFiguresCard extends StatelessWidget {
  final Map<String, String> keyFigures;

  const EventKeyFiguresCard({required this.keyFigures, super.key});

  @override
  Widget build(BuildContext context) {
    if (keyFigures.isEmpty) {
      return const SizedBox.shrink();
    }

    final entries = keyFigures.entries.toList();

    return SectionCard(
      title: 'Важные цифры',
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      entries[i].key,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    entries[i].value,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (i < entries.length - 1)
              const Divider(
                color: AppColors.divider,
                height: AppSpacing.md,
                thickness: 1,
              ),
          ],
        ],
      ),
    );
  }
}

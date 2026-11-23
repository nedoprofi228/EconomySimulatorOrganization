import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';

/// Экран «О проекте» (макет /more/about).
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('О проекте', style: AppTextStyles.titleMedium),
        elevation: 0,
        actions: const [Offstage(offstage: true, child: Text('about'))],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Главная карточка проекта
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
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: const Icon(
                        Icons.bakery_dining_outlined,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'Экономическая лаборатория',
                      style: AppTextStyles.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Интерактивный учебный симулятор предприятия',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    _buildParamRow(
                      'Дисциплина',
                      'Экономика организации (предприятия)',
                    ),
                    _buildParamRow('Юрисдикция', 'Республика Беларусь'),
                    _buildParamRow('Валюта расчётов', 'Белорусский рубль (Br)'),
                    _buildParamRow('Модель бизнеса', 'Пекарня «Успех»'),
                    _buildParamRow('Версия сборки', '1.0.0 (Release)'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Дисклеймер и академический контекст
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
                      'Учебный контекст и методология',
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Симулятор создан для демонстрации практического применения экономических концепций: '
                      'расчёта себестоимости продукции (CVP-анализ), нормирования оборотных средств, начисления амортизации '
                      'по стандарту РБ, расчёта налоговых обязательств (НДС, налог на прибыль) и управления ликвидностью.\n\n'
                      'Все хозяйственные операции регистрируются методом двойной записи в соответствии с типовым планом счетов РБ.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            FilledButton.icon(
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('Открыть интерактивную книгу'),
              onPressed: () => context.go('/book'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParamRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

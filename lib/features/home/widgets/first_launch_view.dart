import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import 'home_header.dart';

/// Вид главной страницы при первом запуске (макет N25_first_launch.png).
class FirstLaunchView extends StatelessWidget {
  const FirstLaunchView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const HomeHeader(),
        Expanded(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              // Hero баннер «Добро пожаловать!»
              _buildHeroBanner(),
              const SizedBox(height: AppSpacing.lg),

              // Карточка «Как это работает» (3 шага)
              _buildHowItWorksCard(),
              const SizedBox(height: AppSpacing.lg),

              // Кнопка «Начать новую симуляцию»
              FilledButton.icon(
                key: const Key('first_launch_start_button'),
                onPressed: () {
                  context.go(AppRoutePaths.chooseBusiness);
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Начать новую симуляцию'),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Кнопка «Открыть экономическую книгу»
              OutlinedButton.icon(
                key: const Key('first_launch_open_book_button'),
                onPressed: () {
                  context.go(AppRoutePaths.book);
                },
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('Открыть экономическую книгу'),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Быстрый доступ (3 кнопки)
              _buildQuickAccessRow(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBanner() {
    return Card(
      color: AppColors.surfaceSubtle,
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Добро пожаловать!',
                    style: AppTextStyles.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Управляйте пекарней, изучайте экономику и проверяйте решения в симуляции.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Icon(
                Icons.domain_rounded,
                size: 40,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHowItWorksCard() {
    return const Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Как это работает', style: AppTextStyles.titleMedium),
            SizedBox(height: AppSpacing.md),
            _StepItem(
              icon: Icons.precision_manufacturing_rounded,
              stepNumber: 'Шаг 1',
              title: 'Выберите предприятие и условия',
            ),
            Divider(height: AppSpacing.lg),
            _StepItem(
              icon: Icons.schedule_rounded,
              stepNumber: 'Шаг 2',
              title: 'Запустите время и принимайте решения',
            ),
            Divider(height: AppSpacing.lg),
            _StepItem(
              icon: Icons.menu_book_rounded,
              stepNumber: 'Шаг 3',
              title: 'Разбирайте последствия с формулами из книги',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAccessRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickAccessButton(
            icon: Icons.menu_book_rounded,
            title: 'Книга',
            onTap: () => context.go(AppRoutePaths.book),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickAccessButton(
            icon: Icons.article_outlined,
            title: 'Словарь',
            onTap: () => context.go(AppRoutePaths.bookDictionary),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickAccessButton(
            icon: Icons.school_outlined,
            title: 'Проверка знаний',
            onTap: () => context.go(AppRoutePaths.bookQuiz),
          ),
        ),
      ],
    );
  }
}

class _StepItem extends StatelessWidget {
  final IconData icon;
  final String stepNumber;
  final String title;

  const _StepItem({
    required this.icon,
    required this.stepNumber,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Icon(icon, color: AppColors.primaryDark, size: 24),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stepNumber,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickAccessButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _QuickAccessButton({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.xs,
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primaryDark, size: 26),
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

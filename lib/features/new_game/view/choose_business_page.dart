import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../core/widgets/page_header.dart';
import '../cubit/new_game_cubit.dart';

/// Экран выбора типа предприятия (макет 02_choose_business.png).
class ChooseBusinessPage extends StatelessWidget {
  final NewGameCubit? cubit;

  const ChooseBusinessPage({super.key, this.cubit});

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider.value(
        value: cubit!,
        child: const _ChooseBusinessView(),
      );
    }
    return BlocProvider(
      create: (context) => NewGameCubit(),
      child: const _ChooseBusinessView(),
    );
  }
}

class _ChooseBusinessView extends StatelessWidget {
  const _ChooseBusinessView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<NewGameCubit>();
    final state = cubit.state;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(84),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: PageHeader(
              title: 'Выбор предприятия',
              subtitle:
                  'Выберите предприятие, которым будете управлять в симуляции.',
              subtitleMaxLines: 2,
              onBackPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutePaths.home);
                }
              },
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Категории (Все / Производство)
            ChipTabs(
              items: const ['Все', 'Производство'],
              selectedIndex: state.categoryFilter == 'production' ? 1 : 0,
              onSelected: (idx) {
                cubit.setCategory(idx == 1 ? 'production' : 'all');
              },
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка: Пекарня «Успех»
            _EnterpriseSelectionCard(
              title: 'Пекарня «Успех»',
              levelBadge: 'Начальный уровень',
              levelColor: AppColors.primary,
              levelBgColor: AppColors.primaryLight,
              description:
                  'Производство хлеба и выпечки. Вы управляете ценами, выпуском и закупками.',
              icon: Icons.bakery_dining_rounded,
              isSelected: state.selectedBusinessId == 'bakery',
              onTap: () => cubit.selectBusiness('bakery'),
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка: Мебельная фабрика
            _EnterpriseSelectionCard(
              title: 'Мебельная фабрика',
              levelBadge: 'Средний уровень',
              statusBadge: 'Скоро',
              levelColor: AppColors.textSecondary,
              levelBgColor: AppColors.surfaceSubtle,
              description:
                  'Выпуск мебели для дома и офиса. Больше ресурсов и производственных решений.',
              icon: Icons.chair_rounded,
              isSelected: state.selectedBusinessId == 'furniture',
              isComingSoon: true,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Мебельная фабрика в разработке. Доступна Пекарня «Успех».',
                    ),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка: Швейное предприятие
            _EnterpriseSelectionCard(
              title: 'Швейное предприятие',
              levelBadge: 'Сложный уровень',
              statusBadge: 'Скоро',
              levelColor: AppColors.textSecondary,
              levelBgColor: AppColors.surfaceSubtle,
              description: 'Выпуск одежды, управление логистикой и командой.',
              icon: Icons.checkroom_rounded,
              isSelected: state.selectedBusinessId == 'textile',
              isComingSoon: true,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Швейное предприятие в разработке. Доступна Пекарня «Успех».',
                    ),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),

            // Подсказка «Как выбрать»
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Как выбрать',
                          style: AppTextStyles.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'У каждого предприятия свои ресурсы, события и условия работы.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Кнопка перехода к параметрам
            FilledButton.icon(
              key: const Key('choose_business_continue_button'),
              onPressed: () {
                context.go(AppRoutePaths.gameSetup, extra: cubit);
              },
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('К стартовым параметрам'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnterpriseSelectionCard extends StatelessWidget {
  final String title;
  final String levelBadge;
  final String? statusBadge;
  final Color levelColor;
  final Color levelBgColor;
  final String description;
  final IconData icon;
  final bool isSelected;
  final bool isComingSoon;
  final VoidCallback onTap;

  const _EnterpriseSelectionCard({
    required this.title,
    required this.levelBadge,
    this.statusBadge,
    required this.levelColor,
    required this.levelBgColor,
    required this.description,
    required this.icon,
    required this.isSelected,
    this.isComingSoon = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.cardBorder,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusMd,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: levelBgColor,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Icon(
                      icon,
                      color: isComingSoon
                          ? AppColors.textMuted
                          : AppColors.primaryDark,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isComingSoon
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: 2,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: levelBgColor,
                                borderRadius: AppSpacing.borderRadiusSm,
                              ),
                              child: Text(
                                levelBadge,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: levelColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (statusBadge != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: AppSpacing.borderRadiusSm,
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: Text(
                                  statusBadge!,
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: isSelected ? AppColors.primary : AppColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                description,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

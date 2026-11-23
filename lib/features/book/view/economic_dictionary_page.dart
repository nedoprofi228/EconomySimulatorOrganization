import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/glossary_data.dart';
import '../models/book_models.dart';

/// Экран экономического словаря с алфавитной группировкой (макет 12_economic_dictionary).
class EconomicDictionaryPage extends StatefulWidget {
  final List<GlossaryTerm>? terms;

  const EconomicDictionaryPage({super.key, this.terms});

  @override
  State<EconomicDictionaryPage> createState() => _EconomicDictionaryPageState();
}

class _EconomicDictionaryPageState extends State<EconomicDictionaryPage> {
  final TextEditingController _searchController = TextEditingController();
  late final List<GlossaryTerm> _allTerms;
  String _searchQuery = '';
  String? _selectedLetter;

  @override
  void initState() {
    super.initState();
    _allTerms = widget.terms ?? kGlossaryTerms;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<GlossaryTerm> get _filteredTerms {
    return _allTerms.where((item) {
      if (_selectedLetter != null && item.firstLetter != _selectedLetter) {
        return false;
      }
      if (_searchQuery.trim().isEmpty) return true;
      final query = _searchQuery.toLowerCase().trim();
      final inTerm = item.term.toLowerCase().contains(query);
      final inDef = item.definition.toLowerCase().contains(query);
      return inTerm || inDef;
    }).toList();
  }

  Map<String, List<GlossaryTerm>> get _groupedTerms {
    final map = <String, List<GlossaryTerm>>{};
    for (final term in _filteredTerms) {
      final letter = term.firstLetter;
      map.putIfAbsent(letter, () => []).add(term);
    }
    final sortedKeys = map.keys.toList()..sort();
    return {for (final k in sortedKeys) k: map[k]!};
  }

  List<String> get _availableLetters {
    final letters = _allTerms.map((e) => e.firstLetter).toSet().toList();
    letters.sort();
    return letters;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupedTerms;
    final letters = _availableLetters;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Экономический словарь',
              style: AppTextStyles.titleMedium,
            ),
            Text(
              'Термины и понятия модели РБ',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 2,
            ),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Text(
              '12_economic_dictionary',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Поиск термина или определения...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  border: const OutlineInputBorder(
                    borderRadius: AppSpacing.borderRadiusMd,
                    borderSide: BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppSpacing.borderRadiusMd,
                    borderSide: BorderSide(color: AppColors.cardBorder),
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Все'),
                    selected: _selectedLetter == null,
                    onSelected: (selected) {
                      setState(() => _selectedLetter = null);
                    },
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ...letters.map(
                    (l) => Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: FilterChip(
                        label: Text(l),
                        selected: _selectedLetter == l,
                        onSelected: (selected) {
                          setState(() {
                            _selectedLetter = selected ? l : null;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: grouped.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.search_off_rounded,
                            size: 48,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Термины не найдены',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Попробуйте изменить поисковый запрос',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: AppSpacing.screenPadding,
                      itemCount: grouped.length,
                      itemBuilder: (context, index) {
                        final letter = grouped.keys.elementAt(index);
                        final termsInGroup = grouped[letter]!;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.md,
                                bottom: AppSpacing.xs,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: AppSpacing.borderRadiusSm,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      letter,
                                      style: AppTextStyles.titleMedium.copyWith(
                                        color: AppColors.textOnPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    '${termsInGroup.length} ${termsInGroup.length == 1 ? 'термин' : 'термина'}',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...termsInGroup.map(
                              (term) => Card(
                                margin: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xs,
                                ),
                                elevation: 0,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppSpacing.borderRadiusMd,
                                  side: BorderSide(color: AppColors.cardBorder),
                                ),
                                child: Padding(
                                  padding: AppSpacing.cardPadding,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              term.term,
                                              style: AppTextStyles.titleMedium
                                                  .copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                            ),
                                          ),
                                          if (term.lessonId != null)
                                            InkWell(
                                              borderRadius:
                                                  AppSpacing.borderRadiusSm,
                                              onTap: () => context.go(
                                                '/book/lesson?id=${term.lessonId}',
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: AppSpacing.xs,
                                                      vertical: 2,
                                                    ),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.primaryLight,
                                                  borderRadius:
                                                      AppSpacing.borderRadiusSm,
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      'Урок ${term.lessonId}',
                                                      style: AppTextStyles
                                                          .labelSmall
                                                          .copyWith(
                                                            color: AppColors
                                                                .primaryDark,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                    ),
                                                    const SizedBox(width: 2),
                                                    const Icon(
                                                      Icons
                                                          .arrow_forward_ios_rounded,
                                                      size: 10,
                                                      color:
                                                          AppColors.primaryDark,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        term.definition,
                                        style: AppTextStyles.bodyMedium
                                            .copyWith(
                                              color: AppColors.textSecondary,
                                              height: 1.45,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

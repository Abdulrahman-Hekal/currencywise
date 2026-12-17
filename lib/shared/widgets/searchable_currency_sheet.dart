import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../models/exchange_rate_model.dart';
import 'empty_state_view.dart';

/// Searchable modal bottom sheet currency selector shared by Onboarding,
/// Add/Edit Expense, Currency Converter, and Settings (PRD Section 7.5).
class SearchableCurrencySheet extends StatefulWidget {
  const SearchableCurrencySheet({
    super.key,
    required this.currencies,
    this.selectedCode,
    this.title = 'Select currency',
  });

  final List<CurrencyInfoModel> currencies;
  final String? selectedCode;
  final String title;

  /// Opens [SearchableCurrencySheet] as a modal bottom sheet and returns the
  /// selected [CurrencyInfoModel], or `null` if dismissed.
  static Future<CurrencyInfoModel?> show(
    BuildContext context, {
    required List<CurrencyInfoModel> currencies,
    String? selectedCode,
    String title = 'Select currency',
  }) {
    return showModalBottomSheet<CurrencyInfoModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SearchableCurrencySheet(
        currencies: currencies,
        selectedCode: selectedCode,
        title: title,
      ),
    );
  }

  @override
  State<SearchableCurrencySheet> createState() =>
      _SearchableCurrencySheetState();
}

class _SearchableCurrencySheetState extends State<SearchableCurrencySheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CurrencyInfoModel> get _filteredCurrencies {
    final normalizedQuery = _query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return widget.currencies;
    }
    return widget.currencies
        .where(
          (currency) =>
              currency.code.toLowerCase().contains(normalizedQuery) ||
              currency.name.toLowerCase().contains(normalizedQuery),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedNormalized = widget.selectedCode?.trim().toUpperCase();
    final filtered = _filteredCurrencies;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by code or name (e.g. EGP, USD)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            Expanded(
              child: filtered.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No matching currencies',
                      message: 'Try another currency code or name.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(indent: 72),
                      itemBuilder: (context, index) {
                        final currency = filtered[index];
                        final isSelected =
                            currency.code.toUpperCase() == selectedNormalized;
                        return ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.softTint(
                                      theme.colorScheme.primary,
                                      isDark: isDark,
                                    )
                                  : (isDark
                                      ? AppColors.darkSubtleSurface
                                      : AppColors.lightSubtleSurface),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              currency.code,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          title: Text(
                            currency.name,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            '${currency.code} • ${currency.symbol}',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: isSelected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: theme.colorScheme.primary,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(currency),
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

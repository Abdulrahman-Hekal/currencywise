import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/constants/currency_metadata.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/models/app_settings_model.dart';
import '../../shared/models/budget_model.dart';
import '../../shared/models/category_model.dart';
import '../../shared/models/exchange_rate_model.dart';
import '../../shared/models/transaction_filter.dart';
import '../../shared/models/transaction_model.dart';
import '../../shared/repositories/budget_repository.dart';
import '../../shared/repositories/category_repository.dart';
import '../../shared/repositories/csv_export_service.dart';
import '../../shared/repositories/exchange_rate_cache_data_source.dart';
import '../../shared/repositories/exchange_rate_repository.dart';
import '../../shared/repositories/preferences_repository.dart';
import '../../shared/repositories/transaction_repository.dart';

/// Phase 1 in-memory defaults used until Members 3, 4, and 9 wire the
/// production SQLite, Frankfurter HTTP, and CSV export implementations into
/// `AppDependencies`.
class InMemoryPreferencesRepository implements PreferencesRepository {
  AppSettingsModel _settings = const AppSettingsModel.defaults();

  @override
  Future<AppSettingsModel> loadSettings() async => _settings;

  @override
  Future<bool> isOnboardingCompleted() async => _settings.onboardingCompleted;

  @override
  Future<String> getBaseCurrencyCode() async => _settings.baseCurrencyCode;

  @override
  Future<void> completeOnboarding({required String baseCurrencyCode}) async {
    _settings = _settings.copyWith(
      onboardingCompleted: true,
      baseCurrencyCode: baseCurrencyCode.toUpperCase(),
    );
  }

  @override
  Future<void> setBaseCurrencyCode(String currencyCode) async {
    _settings = _settings.copyWith(
      baseCurrencyCode: currencyCode.toUpperCase(),
    );
  }

  @override
  Future<void> setThemePreference(AppThemePreference preference) async {
    _settings = _settings.copyWith(themePreference: preference);
  }

  @override
  Future<void> clearAllPreferences() async {
    _settings = const AppSettingsModel.defaults();
  }
}

class InMemoryCategoryRepository implements CategoryRepository {
  InMemoryCategoryRepository()
      : _categories = CategoryConstants.seedCategories
            .map(
              (spec) => CategoryModel(
                id: spec.id,
                name: spec.name,
                iconKey: spec.iconKey,
                colorHex: spec.colorHex,
                isDefault: true,
                createdAt: DateTime.utc(2026, 1, 1),
              ),
            )
            .toList(growable: false);

  final List<CategoryModel> _categories;

  @override
  Future<List<CategoryModel>> getCategories() async =>
      List.unmodifiable(_categories);

  @override
  Future<CategoryModel?> getCategoryById(String id) async {
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }
}

class InMemoryTransactionRepository implements TransactionRepository {
  final Map<String, TransactionModel> _store = {};

  @override
  Future<List<TransactionModel>> getTransactions({
    TransactionFilter? filter,
  }) async {
    var list = _store.values.toList();
    if (filter != null) {
      final q = filter.searchQuery.trim().toLowerCase();
      if (q.isNotEmpty) {
        list = list.where((t) {
          final inTitle = t.title.toLowerCase().contains(q);
          final inNote = (t.note ?? '').toLowerCase().contains(q);
          return inTitle || inNote;
        }).toList();
      }
      if (filter.categoryId != null) {
        list = list.where((t) => t.categoryId == filter.categoryId).toList();
      }
      if (filter.currencyCode != null) {
        list = list
            .where((t) =>
                t.currencyCode.toUpperCase() ==
                filter.currencyCode!.toUpperCase())
            .toList();
      }
      if (filter.conversionStatus != null) {
        list = list
            .where((t) => t.conversionStatus == filter.conversionStatus)
            .toList();
      }
      if (filter.startDate != null) {
        final start = DateTime(
          filter.startDate!.year,
          filter.startDate!.month,
          filter.startDate!.day,
        );
        list = list.where((t) => !t.occurredOn.isBefore(start)).toList();
      }
      if (filter.endDate != null) {
        final end = DateTime(
          filter.endDate!.year,
          filter.endDate!.month,
          filter.endDate!.day,
        );
        list = list.where((t) => !t.occurredOn.isAfter(end)).toList();
      }

      list.sort((a, b) {
        return switch (filter.sortOrder) {
          TransactionSortOrder.newest => b.occurredOn.compareTo(a.occurredOn),
          TransactionSortOrder.oldest => a.occurredOn.compareTo(b.occurredOn),
          TransactionSortOrder.highestAmount => (b.baseAmountMinor ?? b.amountMinor)
              .compareTo(a.baseAmountMinor ?? a.amountMinor),
          TransactionSortOrder.lowestAmount => (a.baseAmountMinor ?? a.amountMinor)
              .compareTo(b.baseAmountMinor ?? b.amountMinor),
        };
      });
    } else {
      list.sort((a, b) => b.occurredOn.compareTo(a.occurredOn));
    }
    return list;
  }

  @override
  Future<List<TransactionModel>> getRecentTransactions({int limit = 5}) async {
    final all = await getTransactions();
    return all.take(limit).toList(growable: false);
  }

  @override
  Future<List<TransactionModel>> getTransactionsForMonth(String monthKey) async {
    final all = await getTransactions();
    return all
        .where((t) => AppDateUtils.toMonthKey(t.occurredOn) == monthKey)
        .toList(growable: false);
  }

  @override
  Future<List<TransactionModel>> getPendingTransactions() async {
    final all = await getTransactions();
    return all.where((t) => t.isPending).toList(growable: false);
  }

  @override
  Future<TransactionModel?> getTransactionById(String id) async => _store[id];

  @override
  Future<int> getTransactionCount() async => _store.length;

  @override
  Future<void> saveTransaction(TransactionModel transaction) async {
    _store[transaction.id] = transaction;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _store.remove(id);
  }

  @override
  Future<void> clearAllTransactions() async {
    _store.clear();
  }
}

class InMemoryBudgetRepository implements BudgetRepository {
  final Map<String, BudgetModel> _store = {};

  @override
  Future<List<BudgetModel>> getBudgetsForMonth(String monthKey) async {
    return _store.values
        .where((b) => b.monthKey == monthKey)
        .toList(growable: false);
  }

  @override
  Future<BudgetModel?> getOverallBudget(String monthKey) async {
    for (final budget in _store.values) {
      if (budget.monthKey == monthKey && budget.isOverall) {
        return budget;
      }
    }
    return null;
  }

  @override
  Future<void> saveBudget(BudgetModel budget) async {
    _store.removeWhere(
      (_, existing) =>
          existing.monthKey == budget.monthKey &&
          existing.scopeKey == budget.scopeKey &&
          existing.id != budget.id,
    );
    _store[budget.id] = budget;
  }

  @override
  Future<void> deleteBudget(String id) async {
    _store.remove(id);
  }

  @override
  Future<void> clearAllBudgets() async {
    _store.clear();
  }
}

class InMemoryExchangeRateCacheDataSource
    implements ExchangeRateCacheDataSource {
  final Map<String, ExchangeRateModel> _store = {};

  String _key(String base, String quote, DateTime observationDate) {
    return '${base.toUpperCase()}_${quote.toUpperCase()}_'
        '${AppDateUtils.toIsoDateString(observationDate)}';
  }

  @override
  Future<ExchangeRateModel?> getLatestCachedRate({
    required String baseCode,
    required String quoteCode,
  }) async {
    final base = baseCode.toUpperCase();
    final quote = quoteCode.toUpperCase();
    final matches = _store.values
        .where((r) => r.fromCurrency == base && r.toCurrency == quote)
        .toList()
      ..sort((a, b) {
        final dateCmp = b.observationDate.compareTo(a.observationDate);
        return dateCmp != 0 ? dateCmp : b.fetchedAt.compareTo(a.fetchedAt);
      });
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Future<ExchangeRateModel?> getCachedRateOnOrBefore({
    required String baseCode,
    required String quoteCode,
    required DateTime targetDate,
    int maxLookbackDays = 7,
  }) async {
    final base = baseCode.toUpperCase();
    final quote = quoteCode.toUpperCase();
    final targetDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final earliestDay = targetDay.subtract(Duration(days: maxLookbackDays));
    final matches = _store.values.where((r) {
      if (r.fromCurrency != base || r.toCurrency != quote) return false;
      final obs = DateTime(
        r.observationDate.year,
        r.observationDate.month,
        r.observationDate.day,
      );
      return !obs.isAfter(targetDay) && !obs.isBefore(earliestDay);
    }).toList()
      ..sort((a, b) {
        final dateCmp = b.observationDate.compareTo(a.observationDate);
        return dateCmp != 0 ? dateCmp : b.fetchedAt.compareTo(a.fetchedAt);
      });
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Future<void> upsertRate(ExchangeRateModel rate) async {
    _store[_key(rate.fromCurrency, rate.toCurrency, rate.observationDate)] =
        rate;
  }

  @override
  Future<DateTime?> getLastSuccessfulFetchTime() async {
    if (_store.isEmpty) return null;
    var latest = _store.values.first.fetchedAt;
    for (final rate in _store.values) {
      if (rate.fetchedAt.isAfter(latest)) {
        latest = rate.fetchedAt;
      }
    }
    return latest;
  }

  @override
  Future<void> clearCache() async {
    _store.clear();
  }
}

class StubExchangeRateRepository implements ExchangeRateRepository {
  @override
  Future<RateLookupResult> getLatestRate({
    required String fromCurrency,
    required String toCurrency,
  }) async {
    return _lookup(fromCurrency, toCurrency, DateTime.now());
  }

  @override
  Future<RateLookupResult> getRateForDate({
    required String fromCurrency,
    required String toCurrency,
    required DateTime date,
  }) async {
    return _lookup(fromCurrency, toCurrency, date);
  }

  RateLookupResult _lookup(String from, String to, DateTime date) {
    final normalizedFrom = from.trim().toUpperCase();
    final normalizedTo = to.trim().toUpperCase();
    if (normalizedFrom == normalizedTo) {
      return RateLookupSuccess(
        exchangeRate: ExchangeRateModel(
          fromCurrency: normalizedFrom,
          toCurrency: normalizedTo,
          rate: '1',
          observationDate: date,
          fetchedAt: DateTime.now().toUtc(),
          provider: AppConstants.frankfurterProviderName,
        ),
        source: RateSource.identity,
      );
    }
    return const RateLookupUnavailable(
      failure: RateUnavailableFailure(
        userMessage:
            'Exchange-rate service is not yet wired in Phase 1. Connect Member 4 implementation.',
      ),
    );
  }

  @override
  Future<List<CurrencyInfoModel>> getSupportedCurrencies() async {
    return CurrencyMetadataRegistry.fallbackCurrencies
        .map(
          (c) => CurrencyInfoModel(
            code: c.code,
            name: c.name,
            symbol: c.symbol,
            fractionDigits: c.fractionDigits,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<DateTime?> getLastSuccessfulFetchTime() async => null;

  @override
  Future<void> clearCache() async {}
}

class StubCsvExportService implements CsvExportService {
  @override
  Future<String> exportTransactionsToCsvFile({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
  }) async {
    throw const AppException(
      UnexpectedFailure(
        userMessage:
            'CSV export will be available after Phase 9 implementation.',
      ),
    );
  }

  @override
  Future<void> shareCsvFile(String filePath) async {}
}

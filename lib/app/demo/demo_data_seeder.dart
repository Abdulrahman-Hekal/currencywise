import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/models/budget_model.dart';
import '../../shared/models/exchange_rate_model.dart';
import '../../shared/models/transaction_model.dart';
import '../../shared/repositories/budget_repository.dart';
import '../../shared/repositories/exchange_rate_cache_data_source.dart';
import '../../shared/repositories/preferences_repository.dart';
import '../../shared/repositories/transaction_repository.dart';

/// Populates realistic multi-month, multi-currency demo data when the app is
/// launched with `--dart-define=DEMO_SEED=true`.
abstract final class DemoDataSeeder {
  static Future<void> seedIfEmpty({
    required TransactionRepository transactionRepository,
    required BudgetRepository budgetRepository,
    required PreferencesRepository preferencesRepository,
    required ExchangeRateCacheDataSource rateCacheDataSource,
    bool showOnboarding = false,
    DateTime? anchorDate,
  }) async {
    final existingCount = await transactionRepository.getTransactionCount();
    if (existingCount > 0) return;

    final now = anchorDate ?? DateTime.now();
    final nowUtc = now.toUtc();
    final currentMonthKey = AppDateUtils.toMonthKey(now);
    final monthKeys = AppDateUtils.lastNMonthKeys(now, 6);

    DateTime dayInMonth(String monthKey, int day) {
      final parsed = AppDateUtils.parseMonthKey(monthKey);
      final maxDay = DateTime(parsed.year, parsed.month + 1, 0).day;
      final clampedDay = day.clamp(1, maxDay);
      return DateTime(parsed.year, parsed.month, clampedDay);
    }

    // 1. Seed cached exchange rates so offline converter & retries work on demo day.
    final rateObsDate = DateTime(now.year, now.month, now.day);
    final cachedRates = [
      ExchangeRateModel(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
        rate: '50.25',
        observationDate: rateObsDate,
        fetchedAt: nowUtc,
        provider: AppConstants.frankfurterProviderName,
      ),
      ExchangeRateModel(
        fromCurrency: 'EUR',
        toCurrency: 'EGP',
        rate: '52.80',
        observationDate: rateObsDate,
        fetchedAt: nowUtc,
        provider: AppConstants.frankfurterProviderName,
      ),
      ExchangeRateModel(
        fromCurrency: 'GBP',
        toCurrency: 'EGP',
        rate: '63.40',
        observationDate: rateObsDate,
        fetchedAt: nowUtc,
        provider: AppConstants.frankfurterProviderName,
      ),
      ExchangeRateModel(
        fromCurrency: 'SAR',
        toCurrency: 'EGP',
        rate: '13.38',
        observationDate: rateObsDate,
        fetchedAt: nowUtc,
        provider: AppConstants.frankfurterProviderName,
      ),
    ];
    for (final rate in cachedRates) {
      await rateCacheDataSource.upsertRate(rate);
    }

    // 2. Seed current-month transactions (EGP + converted foreign + 1 pending).
    final currentMonthTxs = <TransactionModel>[
      TransactionModel(
        id: 'demo-cur-1',
        title: 'Groceries & Fresh Market',
        amountMinor: 145000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.foodDrinksId,
        note: 'Weekly groceries',
        occurredOn: dayInMonth(currentMonthKey, now.day),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 145000,
        baseFractionDigits: 2,
        fxRate: '1',
        fxRateDate: dayInMonth(currentMonthKey, now.day),
        fxProvider: AppConstants.frankfurterProviderName,
        conversionStatus: ConversionStatus.converted,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TransactionModel(
        id: 'demo-cur-2',
        title: 'Cloud Hosting Subscription',
        amountMinor: 1850,
        currencyCode: 'USD',
        fractionDigits: 2,
        categoryId: CategoryConstants.billsUtilitiesId,
        note: 'Monthly student server',
        occurredOn: dayInMonth(currentMonthKey, now.day - 1),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 92963,
        baseFractionDigits: 2,
        fxRate: '50.25',
        fxRateDate: dayInMonth(currentMonthKey, now.day - 1),
        fxProvider: AppConstants.frankfurterProviderName,
        conversionStatus: ConversionStatus.converted,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TransactionModel(
        id: 'demo-cur-3',
        title: 'Campus Coffee & Snacks',
        amountMinor: 38000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.foodDrinksId,
        occurredOn: dayInMonth(currentMonthKey, now.day - 2),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 38000,
        baseFractionDigits: 2,
        fxRate: '1',
        fxRateDate: dayInMonth(currentMonthKey, now.day - 2),
        fxProvider: AppConstants.frankfurterProviderName,
        conversionStatus: ConversionStatus.converted,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TransactionModel(
        id: 'demo-cur-4',
        title: 'Winter Jacket',
        amountMinor: 215000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.shoppingId,
        occurredOn: dayInMonth(currentMonthKey, now.day - 3),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 215000,
        baseFractionDigits: 2,
        fxRate: '1',
        fxRateDate: dayInMonth(currentMonthKey, now.day - 3),
        fxProvider: AppConstants.frankfurterProviderName,
        conversionStatus: ConversionStatus.converted,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TransactionModel(
        id: 'demo-cur-5',
        title: 'Design Course E-Book',
        amountMinor: 2400,
        currencyCode: 'EUR',
        fractionDigits: 2,
        categoryId: CategoryConstants.educationId,
        note: 'Digital textbook purchase',
        occurredOn: dayInMonth(currentMonthKey, now.day - 4),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 126720,
        baseFractionDigits: 2,
        fxRate: '52.80',
        fxRateDate: dayInMonth(currentMonthKey, now.day - 4),
        fxProvider: AppConstants.frankfurterProviderName,
        conversionStatus: ConversionStatus.converted,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TransactionModel(
        id: 'demo-cur-6',
        title: 'Metro & Ride-Share Pass',
        amountMinor: 92000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.transportationId,
        occurredOn: dayInMonth(currentMonthKey, now.day - 5),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 92000,
        baseFractionDigits: 2,
        fxRate: '1',
        fxRateDate: dayInMonth(currentMonthKey, now.day - 5),
        fxProvider: AppConstants.frankfurterProviderName,
        conversionStatus: ConversionStatus.converted,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TransactionModel(
        id: 'demo-cur-7',
        title: 'Airport Shuttle (Offline)',
        amountMinor: 1500,
        currencyCode: 'USD',
        fractionDigits: 2,
        categoryId: CategoryConstants.travelId,
        note: 'Recorded while offline — ready for Retry Conversion demo',
        occurredOn: dayInMonth(currentMonthKey, now.day - 1),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: null,
        baseFractionDigits: 2,
        fxRate: null,
        fxRateDate: null,
        fxProvider: null,
        conversionStatus: ConversionStatus.pending,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    for (final tx in currentMonthTxs) {
      await transactionRepository.saveTransaction(tx);
    }

    // 3. Seed previous 5 months so Analytics 6-month trend & comparison are rich.
    final historicalSpecs = [
      (monthIdx: 0, amountMinor: 420000, cat: CategoryConstants.foodDrinksId),
      (monthIdx: 1, amountMinor: 510000, cat: CategoryConstants.shoppingId),
      (monthIdx: 2, amountMinor: 465000, cat: CategoryConstants.billsUtilitiesId),
      (monthIdx: 3, amountMinor: 590000, cat: CategoryConstants.educationId),
      (monthIdx: 4, amountMinor: 615000, cat: CategoryConstants.foodDrinksId),
    ];

    for (final spec in historicalSpecs) {
      final mKey = monthKeys[spec.monthIdx];
      final date = dayInMonth(mKey, 15);
      await transactionRepository.saveTransaction(
        TransactionModel(
          id: 'demo-hist-${spec.monthIdx}',
          title: '${AppDateUtils.formatShortMonth(mKey)} Living Expenses',
          amountMinor: spec.amountMinor,
          currencyCode: 'EGP',
          fractionDigits: 2,
          categoryId: spec.cat,
          occurredOn: date,
          baseCurrencyCode: 'EGP',
          baseAmountMinor: spec.amountMinor,
          baseFractionDigits: 2,
          fxRate: '1',
          fxRateDate: date,
          fxProvider: AppConstants.frankfurterProviderName,
          conversionStatus: ConversionStatus.converted,
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
      );
    }

    // 4. Seed current-month overall and category budgets.
    final budgets = [
      BudgetModel(
        id: 'demo-budget-overall',
        monthKey: currentMonthKey,
        scopeKey: BudgetModel.overallScopeKey,
        categoryId: null,
        amountMinor: 1200000, // EGP 12,000.00
        currencyCode: 'EGP',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      BudgetModel(
        id: 'demo-budget-food',
        monthKey: currentMonthKey,
        scopeKey: CategoryConstants.foodDrinksId,
        categoryId: CategoryConstants.foodDrinksId,
        amountMinor: 350000, // EGP 3,500.00 (on track)
        currencyCode: 'EGP',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      BudgetModel(
        id: 'demo-budget-shopping',
        monthKey: currentMonthKey,
        scopeKey: CategoryConstants.shoppingId,
        categoryId: CategoryConstants.shoppingId,
        amountMinor: 200000, // EGP 2,000.00 (exceeded at EGP 2,150.00)
        currencyCode: 'EGP',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      BudgetModel(
        id: 'demo-budget-transport',
        monthKey: currentMonthKey,
        scopeKey: CategoryConstants.transportationId,
        categoryId: CategoryConstants.transportationId,
        amountMinor: 110000, // EGP 1,100.00 (near limit at EGP 920.00)
        currencyCode: 'EGP',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    for (final budget in budgets) {
      await budgetRepository.saveBudget(budget);
    }

    // 5. Configure onboarding / base currency preference.
    if (!showOnboarding) {
      await preferencesRepository.completeOnboarding(baseCurrencyCode: 'EGP');
    } else {
      await preferencesRepository.setBaseCurrencyCode('EGP');
    }
  }
}

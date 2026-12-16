/// Application-wide constants shared across all CurrencyWise modules.
abstract final class AppConstants {
  static const String appName = 'CurrencyWise';
  static const String appTagline = 'Smart Currency & Expense Tracker';
  static const String appVersion = '1.0.0';

  // Currency & formatting defaults
  static const String defaultBaseCurrencyCode = 'EGP';

  // Local persistence
  static const String databaseName = 'currencywise.db';
  static const int databaseVersion = 1;

  // SharedPreferences keys
  static const String prefOnboardingCompleted = 'onboarding_completed';
  static const String prefBaseCurrencyCode = 'base_currency_code';
  static const String prefThemeMode = 'theme_mode';
  static const String prefLocaleCode = 'locale_code';

  // Frankfurter API v2
  static const String frankfurterHost = 'api.frankfurter.dev';
  static const String frankfurterApiVersionPrefix = '/v2';
  static const String frankfurterProviderName = 'Frankfurter';
  static const Duration apiTimeout = Duration(seconds: 12);
  static const Duration latestRateCacheTtl = Duration(hours: 6);
  static const int historicalFallbackLookbackDays = 7;

  // Validation limits (PRD Section 5.3)
  static const int minExpenseTitleLength = 2;
  static const int maxExpenseTitleLength = 60;
  static const int maxExpenseNoteLength = 250;

  // Required PRD notices (PRD Section 7.6 & 9.7)
  static const String exchangeRateDisclaimer =
      'Reference rates are indicative and may differ from bank or '
      'cash-exchange rates.';
  static const String exchangeRateAttribution =
      'Exchange-rate reference data provided by Frankfurter (frankfurter.dev). '
      'Rates are indicative and may differ from bank, card, cash-exchange, '
      'or remittance rates.';
}

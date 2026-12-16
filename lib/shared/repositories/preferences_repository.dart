import '../models/app_settings_model.dart';

/// Abstraction over lightweight local preferences (`shared_preferences`).
abstract interface class PreferencesRepository {
  Future<AppSettingsModel> loadSettings();

  Future<bool> isOnboardingCompleted();

  Future<String> getBaseCurrencyCode();

  Future<void> completeOnboarding({required String baseCurrencyCode});

  Future<void> setBaseCurrencyCode(String currencyCode);

  Future<void> setThemePreference(AppThemePreference preference);

  Future<void> clearAllPreferences();
}

import 'package:shared_preferences/shared_preferences.dart';
import 'package:currencywise/shared/models/app_settings_model.dart';
import 'package:currencywise/shared/repositories/preferences_repository.dart';
import 'package:currencywise/core/constants/app_constants.dart';

class PreferencesRepositoryImpl implements PreferencesRepository {
  PreferencesRepositoryImpl({required this.preferences});

  final SharedPreferences preferences;

  static const String _onboardingKey = AppConstants.prefOnboardingCompleted;
  static const String _baseCurrencyKey = AppConstants.prefBaseCurrencyCode;
  static const String _themeKey = AppConstants.prefThemeMode;
  static const String _localeKey = AppConstants.prefLocaleCode;

  @override
  Future<AppSettingsModel> loadSettings() async {
    return AppSettingsModel(
      onboardingCompleted: preferences.getBool(_onboardingKey) ?? false,
      baseCurrencyCode:
          preferences.getString(_baseCurrencyKey) ??
          AppConstants.defaultBaseCurrencyCode,
      themePreference: AppThemePreference.fromStorage(
        preferences.getString(_themeKey),
      ),
      localeCode: preferences.getString(_localeKey) ?? 'en',
    );
  }

  @override
  Future<bool> isOnboardingCompleted() async {
    return preferences.getBool(_onboardingKey) ?? false;
  }

  @override
  Future<String> getBaseCurrencyCode() async {
    return preferences.getString(_baseCurrencyKey) ??
        AppConstants.defaultBaseCurrencyCode;
  }

  @override
  Future<void> completeOnboarding({required String baseCurrencyCode}) async {
    await preferences.setBool(_onboardingKey, true);
    await preferences.setString(
      _baseCurrencyKey,
      baseCurrencyCode.toUpperCase(),
    );
  }

  @override
  Future<void> setBaseCurrencyCode(String currencyCode) async {
    await preferences.setString(_baseCurrencyKey, currencyCode.toUpperCase());
  }

  @override
  Future<void> setThemePreference(AppThemePreference preference) async {
    await preferences.setString(_themeKey, preference.name);
  }

  @override
  Future<void> clearAllPreferences() async {
    await preferences.clear();
  }
}

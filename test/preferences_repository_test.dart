import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:currencywise/shared/data/repositories/preferences_repository_impl.dart';
import 'package:currencywise/shared/models/app_settings_model.dart';
import 'package:currencywise/core/constants/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Reset SharedPreferences before each test
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // Test for loading default settings when no preferences are saved
  test('Load default settings successfully', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    final settings = await repository.loadSettings();

    expect(settings.onboardingCompleted, isFalse);
    expect(settings.baseCurrencyCode, AppConstants.defaultBaseCurrencyCode);
    expect(settings.themePreference, AppThemePreference.system);
    expect(settings.localeCode, 'en');
  });

  // Test for loading previously saved settings
  test('Load saved settings successfully', () async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'base_currency_code': 'USD',
      'theme_mode': 'dark',
      'locale_code': 'ar',
    });

    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    final settings = await repository.loadSettings();

    expect(settings.onboardingCompleted, isTrue);
    expect(settings.baseCurrencyCode, 'USD');
    expect(settings.themePreference, AppThemePreference.dark);
    expect(settings.localeCode, 'ar');
  });

  // Test for checking onboarding completion status
  test('Check onboarding completion status', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    expect(await repository.isOnboardingCompleted(), isFalse);

    await preferences.setBool('onboarding_completed', true);

    expect(await repository.isOnboardingCompleted(), isTrue);
  });

  // Test for retrieving the base currency code
  test('Get base currency code successfully', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    expect(
      await repository.getBaseCurrencyCode(),
      AppConstants.defaultBaseCurrencyCode,
    );

    await preferences.setString('base_currency_code', 'USD');

    expect(await repository.getBaseCurrencyCode(), 'USD');
  });

  // Test for completing onboarding and saving the base currency
  test('Complete onboarding successfully', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    await repository.completeOnboarding(baseCurrencyCode: 'usd');

    expect(preferences.getBool('onboarding_completed'), isTrue);
    expect(preferences.getString('base_currency_code'), 'USD');
  });

  // Test for updating the base currency code
  test('Set base currency code successfully', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    await repository.setBaseCurrencyCode('usd');

    expect(preferences.getString('base_currency_code'), 'USD');
  });

  // Test for updating the theme preference
  test('Set theme preference successfully', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    await repository.setThemePreference(AppThemePreference.dark);

    expect(preferences.getString('theme_mode'), 'dark');
  });

  // Test for clearing all saved preferences
  test('Clear all preferences successfully', () async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'base_currency_code': 'USD',
      'theme_mode': 'dark',
      'locale_code': 'ar',
    });

    final preferences = await SharedPreferences.getInstance();
    final repository = PreferencesRepositoryImpl(preferences: preferences);

    await repository.clearAllPreferences();

    expect(preferences.getKeys(), isEmpty);
  });
}

import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

enum AppThemePreference {
  system,
  light,
  dark;

  ThemeMode toThemeMode() {
    return switch (this) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };
  }

  static AppThemePreference fromStorage(String? value) {
    return switch (value) {
      'light' => AppThemePreference.light,
      'dark' => AppThemePreference.dark,
      _ => AppThemePreference.system,
    };
  }
}

/// Lightweight local preferences stored via `shared_preferences` (PRD Section 10.3).
class AppSettingsModel extends Equatable {
  const AppSettingsModel({
    required this.onboardingCompleted,
    required this.baseCurrencyCode,
    required this.themePreference,
    this.localeCode = 'en',
  });

  const AppSettingsModel.defaults()
      : onboardingCompleted = false,
        baseCurrencyCode = AppConstants.defaultBaseCurrencyCode,
        themePreference = AppThemePreference.system,
        localeCode = 'en';

  final bool onboardingCompleted;
  final String baseCurrencyCode;
  final AppThemePreference themePreference;
  final String localeCode;

  AppSettingsModel copyWith({
    bool? onboardingCompleted,
    String? baseCurrencyCode,
    AppThemePreference? themePreference,
    String? localeCode,
  }) {
    return AppSettingsModel(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      themePreference: themePreference ?? this.themePreference,
      localeCode: localeCode ?? this.localeCode,
    );
  }

  @override
  List<Object?> get props => [
        onboardingCompleted,
        baseCurrencyCode,
        themePreference,
        localeCode,
      ];
}

import 'package:equatable/equatable.dart';

import '../../core/errors/app_failure.dart';

sealed class AppStartupState extends Equatable {
  const AppStartupState();

  @override
  List<Object?> get props => [];
}

class AppStartupInitial extends AppStartupState {
  const AppStartupInitial();
}

class AppStartupLoading extends AppStartupState {
  const AppStartupLoading();
}

class AppStartupOnboardingRequired extends AppStartupState {
  const AppStartupOnboardingRequired();
}

class AppStartupReady extends AppStartupState {
  const AppStartupReady({required this.baseCurrencyCode});

  final String baseCurrencyCode;

  @override
  List<Object?> get props => [baseCurrencyCode];
}

class AppStartupFailure extends AppStartupState {
  const AppStartupFailure({required this.failure});

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}

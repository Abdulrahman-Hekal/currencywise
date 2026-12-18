import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/analytics_models.dart';

enum AnalyticsStatus {
  initial,
  loading,
  loaded,
  failure,
}

class AnalyticsState extends Equatable {
  const AnalyticsState({
    this.status = AnalyticsStatus.initial,
    required this.monthKey,
    this.baseCurrencyCode = AppConstants.defaultBaseCurrencyCode,
    this.summary,
    this.failure,
  });

  final AnalyticsStatus status;
  final String monthKey;
  final String baseCurrencyCode;
  final AnalyticsSummary? summary;
  final AppFailure? failure;

  bool get isLoading => status == AnalyticsStatus.loading;

  AnalyticsState copyWith({
    AnalyticsStatus? status,
    String? monthKey,
    String? baseCurrencyCode,
    AnalyticsSummary? Function()? summary,
    AppFailure? Function()? failure,
  }) {
    return AnalyticsState(
      status: status ?? this.status,
      monthKey: monthKey ?? this.monthKey,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      summary: summary != null ? summary() : this.summary,
      failure: failure != null ? failure() : this.failure,
    );
  }

  @override
  List<Object?> get props => [
        status,
        monthKey,
        baseCurrencyCode,
        summary,
        failure,
      ];
}

import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/dashboard_summary_model.dart';

/// Lifecycle of the dashboard load (DASH-09).
enum DashboardStatus {
  initial,
  loading,
  ready,
  failure,
}

/// State of the Home tab.
///
/// The state keeps the last successful [summary] on purpose: when a refresh
/// fails, the screen keeps showing real numbers with a "stale data" notice
/// instead of emptying itself.
class DashboardState extends Equatable {
  const DashboardState({
    this.monthKey = '',
    this.status = DashboardStatus.initial,
    this.summary,
    this.failure,
    this.isRefreshing = false,
    this.baseCurrencyCode = AppConstants.defaultBaseCurrencyCode,
  });

  /// Month being shown, as a `YYYY-MM` key.
  final String monthKey;

  final DashboardStatus status;

  /// Last successful data, kept across a failed refresh.
  final DashboardSummaryModel? summary;

  /// Why the last load failed, when it did.
  final AppFailure? failure;

  /// A reload is running while the previous numbers stay on screen.
  final bool isRefreshing;

  final String baseCurrencyCode;

  /// User-facing error text, or `null` when there is nothing wrong.
  String? get errorMessage => failure?.userMessage;

  /// Nothing to show yet: first load in progress.
  bool get isFirstLoad =>
      status == DashboardStatus.loading && summary == null;

  /// Failed with nothing to fall back on: the screen shows an error page.
  bool get hasBlockingError =>
      status == DashboardStatus.failure && summary == null;

  /// Failed but an earlier load succeeded: keep the numbers, warn the user.
  bool get hasStaleDataNotice =>
      status == DashboardStatus.failure && summary != null;

  bool get hasData => summary != null;

  DashboardState copyWith({
    String? monthKey,
    DashboardStatus? status,
    DashboardSummaryModel? summary,
    AppFailure? Function()? failure,
    bool? isRefreshing,
    String? baseCurrencyCode,
    bool clearFailure = false,
  }) {
    return DashboardState(
      monthKey: monthKey ?? this.monthKey,
      status: status ?? this.status,
      summary: summary ?? this.summary,
      failure: clearFailure ? null : (failure != null ? failure() : this.failure),
      isRefreshing: isRefreshing ?? this.isRefreshing,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
    );
  }

  @override
  List<Object?> get props => [
        monthKey,
        status,
        summary,
        failure,
        isRefreshing,
        baseCurrencyCode,
      ];
}

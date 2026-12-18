import '../models/dashboard_summary_model.dart';

/// Contract between the dashboard and the rest of the application.
///
/// The screen and the Cubit never learn where the numbers come from: SQLite,
/// an in-memory store, or a future API. One call returns one complete picture
/// of the month, so the cards on screen can never disagree about "now".
abstract interface class DashboardRepository {
  Future<DashboardSummaryModel> loadDashboard({
    required String monthKey,
    required String baseCurrencyCode,
  });
}

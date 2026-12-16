import 'dart:async';

/// Categories of local state mutations that should trigger dependent feature
/// Cubits to reload from their repositories (PRD Section 8.4 & 19).
enum DataChangeType {
  transactionChanged,
  budgetChanged,
  settingsChanged,
  exchangeRatesUpdated,
  allDataCleared,
}

/// Lightweight broadcast event bus keeping independent feature Cubits
/// synchronized without coupling Cubits directly to one another.
class DataRefreshBus {
  final StreamController<DataChangeType> _controller =
      StreamController<DataChangeType>.broadcast();

  Stream<DataChangeType> get stream => _controller.stream;

  void notify(DataChangeType changeType) {
    if (!_controller.isClosed) {
      _controller.add(changeType);
    }
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

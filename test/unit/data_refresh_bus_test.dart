import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DataRefreshBus broadcasts change events to listeners', () async {
    final bus = DataRefreshBus();
    final received = <DataChangeType>[];
    final sub = bus.stream.listen(received.add);

    bus.notify(DataChangeType.transactionChanged);
    bus.notify(DataChangeType.budgetChanged);
    await pumpEventQueue();

    expect(received, [
      DataChangeType.transactionChanged,
      DataChangeType.budgetChanged,
    ]);

    await sub.cancel();
    await bus.dispose();
  });
}

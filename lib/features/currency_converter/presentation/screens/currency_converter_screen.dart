import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';

/// Currency Converter screen (PRD Section 5.4 & 7.6).
///
/// Owned by Member 7 (Currency Converter Developer).
class CurrencyConverterScreen extends StatelessWidget {
  const CurrencyConverterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Currency Converter')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Currency Converter (Phase 7 — Member 7)'),
            SizedBox(height: 12),
            Text(
              AppConstants.exchangeRateDisclaimer,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

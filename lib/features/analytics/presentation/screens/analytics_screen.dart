import 'package:material_ui/material_ui.dart';

/// Spending analytics and charts screen (PRD Section 5.6 & 7.7).
///
/// Owned by Member 9 (Analytics & QA Developer).
/// When [embedded] is `true`, this widget is hosted inside [InsightsScreen]
/// and should omit a redundant outer [AppBar].
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, this.embedded = true});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    const content = Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Analytics & Charts (Phase 9 — Member 9)'),
      ),
    );

    if (embedded) return content;

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: content,
    );
  }
}

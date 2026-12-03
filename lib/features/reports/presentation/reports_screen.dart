import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ReportsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navReports)),
      body: EmptyState(
        icon: Icons.pie_chart_outline,
        message: l10n.reportsComingSoon,
      ),
    );
  }
}

import 'package:finance_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// In-app summary of the privacy policy (full text: docs/privacy-policy.md,
/// published for the store listings).
class PrivacyScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyPolicy)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.privacyText, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

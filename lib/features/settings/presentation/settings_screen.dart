import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

final settingsProvider = StreamProvider<SettingsRow>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(
    db.settings,
  )..where((s) => s.id.equals(localUserId))).watchSingle();
});

class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: AsyncValueView(
        value: ref.watch(settingsProvider),
        data: (settings) => ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.currency_exchange),
              title: Text(l10n.settingsBaseCurrency),
              trailing: Text(settings.baseCurrency),
            ),
          ],
        ),
      ),
    );
  }
}

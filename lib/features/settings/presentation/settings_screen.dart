import 'dart:async';

import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/rates/data/rates_service.dart';
import 'package:finance_app/features/security/data/device_authenticator.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

/// Lock timeouts offered in settings.
const List<Duration> lockTimeouts = [
  Duration.zero,
  Duration(minutes: 1),
  Duration(minutes: 5),
  Duration(minutes: 15),
];

class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final version = ref.watch(appVersionProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: AsyncValueView(
        value: ref.watch(settingsProvider),
        data: (settings) => ListView(
          children: [
            _Header(l10n.settingsGeneral),
            ListTile(
              key: const Key('baseCurrency'),
              leading: const Icon(Icons.currency_exchange),
              title: Text(l10n.settingsBaseCurrency),
              trailing: Text(settings.baseCurrency),
              onTap: () =>
                  _pickBaseCurrency(context, ref, settings.baseCurrency),
            ),
            ListTile(
              key: const Key('language'),
              leading: const Icon(Icons.language),
              title: Text(l10n.language),
              trailing: DropdownButton<String?>(
                value: settings.locale,
                underline: const SizedBox(),
                items: [
                  DropdownMenuItem(child: Text(l10n.languageSystem)),
                  // Language names are written in their own language.
                  const DropdownMenuItem(value: 'ru', child: Text('Русский')),
                  const DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: (code) => unawaited(
                  ref.read(settingsRepositoryProvider).setLocale(code),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.trending_up),
              title: Text(l10n.exchangeRates),
              onTap: () => context.push(Routes.rates),
            ),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: Text(l10n.categories),
              onTap: () => context.push(Routes.categories),
            ),
            ListTile(
              leading: const Icon(Icons.savings_outlined),
              title: Text(l10n.budgets),
              onTap: () => context.push(Routes.budgets),
            ),
            ListTile(
              key: const Key('openRecurring'),
              leading: const Icon(Icons.event_repeat),
              title: Text(l10n.recurring),
              onTap: () => context.push(Routes.recurring),
            ),
            _Header(l10n.settingsSecurity),
            SwitchListTile(
              key: const Key('lockSwitch'),
              secondary: const Icon(Icons.lock_outline),
              title: Text(l10n.appLock),
              subtitle: Text(l10n.appLockHint),
              value: settings.pinEnabled,
              onChanged: (value) => _toggleLock(context, ref, enable: value),
            ),
            if (settings.pinEnabled)
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text(l10n.lockAfter),
                trailing: DropdownButton<int>(
                  value:
                      lockTimeouts
                          .map((d) => d.inSeconds)
                          .contains(settings.lockTimeoutSeconds)
                      ? settings.lockTimeoutSeconds
                      : 60,
                  underline: const SizedBox(),
                  items: [
                    for (final d in lockTimeouts)
                      DropdownMenuItem(
                        value: d.inSeconds,
                        child: Text(
                          d == Duration.zero
                              ? l10n.lockImmediately
                              : l10n.lockMinutes(d.inMinutes),
                        ),
                      ),
                  ],
                  onChanged: (s) {
                    if (s == null) return;
                    unawaited(
                      ref
                          .read(settingsRepositoryProvider)
                          .setLockTimeout(Duration(seconds: s)),
                    );
                  },
                ),
              ),
            _Header(l10n.settingsData),
            ListTile(
              key: const Key('openBackup'),
              leading: const Icon(Icons.backup_outlined),
              title: Text(l10n.backupTitle),
              subtitle: Text(l10n.backupSubtitle),
              onTap: () => context.push(Routes.backup),
            ),
            _Header(l10n.settingsAbout),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l10n.privacyPolicy),
              onTap: () => context.push(Routes.privacy),
            ),
            if (version != null)
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(l10n.appVersion),
                trailing: Text(version),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickBaseCurrency(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showDialog<Currency>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.settingsBaseCurrency),
        children: [
          SizedBox(
            height: 400,
            width: 280,
            child: ListView(
              children: [
                for (final c in Currency.all)
                  ListTile(
                    title: Text(c.code),
                    trailing: c.code == current
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => Navigator.of(context).pop(c),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked == null || picked.code == current) return;
    await ref.read(settingsRepositoryProvider).setBaseCurrency(picked);
    // Rates are downloaded against the main currency.
    await ref.read(ratesServiceProvider).refreshIfDue(force: true);
  }

  Future<void> _toggleLock(
    BuildContext context,
    WidgetRef ref, {
    required bool enable,
  }) async {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(deviceAuthenticatorProvider);
    if (enable && !await auth.isSupported()) {
      if (context.mounted) showMessage(context, l10n.lockUnsupported);
      return;
    }
    // Confirm with the device lock both to turn it on and off.
    final ok = await auth.authenticate(l10n.lockReason);
    if (!ok) return;
    await ref.read(settingsRepositoryProvider).setLockEnabled(enabled: enable);
  }
}

class _Header extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

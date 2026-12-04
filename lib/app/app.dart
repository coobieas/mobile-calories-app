import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:finance_app/app/router.dart';
import 'package:finance_app/app/theme.dart';
import 'package:finance_app/features/security/presentation/lock_gate.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class FinanceApp extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(settingsProvider.select((s) => s.value?.locale));
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      // null follows the device language.
      locale: language == null ? null : Locale(language),
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => LockGate(child: child ?? const SizedBox()),
      // Material localizations come from package:material_ui, not from
      // flutter_localizations, so the generated delegate list is not used.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}

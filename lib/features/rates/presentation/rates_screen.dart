import 'package:decimal/decimal.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/accounts/presentation/accounts_providers.dart';
import 'package:finance_app/features/rates/data/exchange_rates_repository.dart';
import 'package:finance_app/features/rates/data/rates_service.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class RatesScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends ConsumerState<RatesScreen> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _refreshing = true);
    final result = await ref
        .read(ratesServiceProvider)
        .refreshIfDue(force: true);
    if (!mounted) return;
    setState(() => _refreshing = false);
    showMessage(context, switch (result) {
      RatesRefreshResult.updated => l10n.ratesUpdated,
      RatesRefreshResult.notNeeded => l10n.ratesNothingToUpdate,
      RatesRefreshResult.failed => l10n.ratesFailed,
    });
  }

  Future<void> _editRate(Currency currency, Currency base, Decimal? current) {
    return showDialog<void>(
      context: context,
      builder: (_) =>
          _ManualRateDialog(currency: currency, base: base, current: current),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final base = ref.watch(baseCurrencyProvider);
    final converter = ref.watch(currencyConverterProvider).value;
    final settings = ref.watch(settingsProvider).value;
    final accounts = ref.watch(accountsWithBalanceProvider).value ?? const [];
    final currencies = {
      for (final a in accounts)
        if (a.currency != base) a.currency,
    }.toList()..sort((a, b) => a.code.compareTo(b.code));
    final updated = settings?.ratesUpdatedAt;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.exchangeRates),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            onPressed: _refreshing ? null : _refresh,
            icon: _refreshing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        children: [
          ListTile(
            title: Text(l10n.settingsBaseCurrency),
            trailing: Text(base.code),
            subtitle: Text(
              updated == null
                  ? l10n.ratesNeverUpdated
                  : l10n.ratesLastUpdated(
                      DateFormat.yMMMd(locale)
                          .add_Hm()
                          .format(updated.toLocal()),
                    ),
            ),
          ),
          const Divider(),
          if (currencies.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.ratesNoForeignAccounts),
            ),
          for (final c in currencies)
            () {
              final rate = converter?.rate(c.code, base.code, DateTime.now());
              return ListTile(
                title: Text('1 ${c.code}'),
                trailing: Text(
                  rate == null
                      ? '—'
                      : '${rate.toStringAsFixed(4)} ${base.code}',
                ),
                subtitle: Text(l10n.tapToSetManualRate),
                onTap: () => _editRate(c, base, rate),
              );
            }(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.ratesSourceNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualRateDialog extends ConsumerStatefulWidget {
  const new({required this.currency, required this.base, this.current});

  final Currency currency;
  final Currency base;
  final Decimal? current;

  @override
  ConsumerState<_ManualRateDialog> createState() => _ManualRateDialogState();
}

class _ManualRateDialogState extends ConsumerState<_ManualRateDialog> {
  late final _controller = TextEditingController(
    text: widget.current?.toStringAsFixed(4),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final text = _controller.text.trim().replaceAll(',', '.');
    final rate = Decimal.tryParse(text);
    if (rate == null || rate <= Decimal.zero) {
      setState(() => _error = l10n.invalidAmount);
      return;
    }
    await ref
        .read(exchangeRatesRepositoryProvider)
        .setManualRate(
          base: widget.currency.code,
          quote: widget.base.code,
          day: DateTime.now(),
          rate: rate.toString(),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.manualRate),
      content: TextField(
        key: const Key('manualRate'),
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          prefixText: '1 ${widget.currency.code} = ',
          suffixText: widget.base.code,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}

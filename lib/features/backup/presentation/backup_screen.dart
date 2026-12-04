import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/backup/data/backup_service.dart';
import 'package:finance_app/features/backup/data/csv_exporter.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Shares a file through the system sheet (Files, Drive, mail, messengers).
typedef FileSharer = Future<bool> Function(
  Uint8List bytes,
  String name,
  String mimeType,
);

final fileSharerProvider = Provider<FileSharer>(
  (ref) => (bytes, name, mimeType) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mimeType, name: name)],
        fileNameOverrides: [name],
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  },
);

/// Picks a file and returns its bytes, or `null` if cancelled.
typedef FileOpener = Future<Uint8List?> Function();

final fileOpenerProvider = Provider<FileOpener>(
  (ref) => () async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return null;
    return await files.first.readAsBytes();
  },
);

class BackupScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _stamp() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _createBackup() async {
    final l10n = AppLocalizations.of(context);
    final password = await _askPassword(confirm: true);
    if (password == null || !mounted) return;
    await _run(() async {
      final bytes = await ref.read(backupServiceProvider).create(password);
      final shared = await ref.read(fileSharerProvider)(
        bytes,
        'finance-${_stamp()}.$backupExtension',
        'application/octet-stream',
      );
      if (shared) {
        await ref
            .read(settingsRepositoryProvider)
            .markBackupDone(DateTime.now());
        if (mounted) showMessage(context, l10n.backupCreated);
      }
    });
  }

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context);
    final bytes = await ref.read(fileOpenerProvider)();
    if (bytes == null || !mounted) return;
    final ok = await confirmAction(
      context,
      title: l10n.restoreConfirmTitle,
      message: l10n.restoreConfirmBody,
      confirmLabel: l10n.restore,
    );
    if (!ok || !mounted) return;
    final password = await _askPassword(confirm: false);
    if (password == null || !mounted) return;
    await _run(() async {
      try {
        await ref.read(backupServiceProvider).restore(bytes, password);
        if (mounted) showMessage(context, l10n.restoreDone);
      } on BackupException catch (e) {
        if (!mounted) return;
        showMessage(context, switch (e.error) {
          BackupError.wrongPassword => l10n.restoreWrongPassword,
          BackupError.newerVersion => l10n.restoreNewerVersion,
          BackupError.invalidFile => l10n.restoreInvalidFile,
        });
      }
    });
  }

  Future<void> _exportCsv({required bool allTime}) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    await _run(() async {
      final range = allTime ? null : DateRange.month(DateTime.now());
      final items = await ref
          .read(transactionsRepositoryProvider)
          .watchDetails(range: range)
          .first;
      final csv = buildTransactionsCsv(
        items.reversed.toList(),
        CsvHeaders(
          date: l10n.csvDate,
          account: l10n.account,
          category: l10n.category,
          type: l10n.csvType,
          amount: l10n.amount,
          currency: l10n.accountCurrency,
          note: l10n.note,
          income: l10n.income,
          expense: l10n.expense,
          transfer: l10n.transfer,
        ),
        locale: locale,
      );
      await ref.read(fileSharerProvider)(
        Uint8List.fromList(utf8.encode(csv)),
        'finance-${allTime ? 'all' : _stamp()}.csv',
        'text/csv',
      );
    });
  }

  Future<String?> _askPassword({required bool confirm}) {
    return showDialog<String>(
      context: context,
      builder: (_) => _PasswordDialog(confirm: confirm),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final last = ref.watch(settingsProvider).value?.lastBackupAt;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.backupExplanation),
            ),
            ListTile(
              key: const Key('createBackup'),
              leading: const Icon(Icons.backup_outlined),
              title: Text(l10n.createBackup),
              subtitle: Text(
                last == null
                    ? l10n.backupNever
                    : l10n.backupLast(
                        DateFormat.yMMMd(locale).format(last.toLocal()),
                      ),
              ),
              onTap: _createBackup,
            ),
            ListTile(
              key: const Key('restoreBackup'),
              leading: const Icon(Icons.restore),
              title: Text(l10n.restoreBackup),
              onTap: _restore,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.table_view_outlined),
              title: Text(l10n.exportCsvMonth),
              onTap: () => _exportCsv(allTime: false),
            ),
            ListTile(
              leading: const Icon(Icons.table_view),
              title: Text(l10n.exportCsvAll),
              onTap: () => _exportCsv(allTime: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const new({required this.confirm});

  final bool confirm;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  static const _minLength = 8;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.confirm ? l10n.backupPasswordTitle : l10n.password),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.confirm) Text(l10n.backupPasswordHint),
            TextFormField(
              key: const Key('password'),
              controller: _password,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.password),
              validator: (v) {
                if (v == null || v.isEmpty) return l10n.requiredField;
                if (widget.confirm && v.length < _minLength) {
                  return l10n.passwordTooShort(_minLength);
                }
                return null;
              },
            ),
            if (widget.confirm)
              TextFormField(
                key: const Key('passwordRepeat'),
                controller: _repeat,
                obscureText: true,
                decoration: InputDecoration(labelText: l10n.passwordRepeat),
                validator: (v) =>
                    v != _password.text ? l10n.passwordMismatch : null,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('passwordOk'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_password.text);
            }
          },
          child: Text(l10n.ok),
        ),
      ],
    );
  }
}

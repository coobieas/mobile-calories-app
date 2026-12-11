import 'dart:async';

import 'package:finance_app/features/security/data/device_authenticator.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Protects the app content:
/// - asks for biometrics / device passcode on launch and after the app was in
///   the background longer than the configured timeout (if the lock is on);
/// - covers the content while the app is inactive, so amounts are not visible
///   in the app switcher.
class LockGate extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> {
  late final AppLifecycleListener _lifecycle;
  bool _decided = false;
  bool _locked = false;
  bool _obscured = false;
  bool _authenticating = false;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => setState(() => _obscured = true),
      onHide: _markBackground,
      onPause: _markBackground,
      onResume: _onResume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// True while any system auth prompt is shown, including the one the
  /// settings screen opens when the lock is switched on.
  bool get _systemPrompt =>
      _authenticating || ref.read(deviceAuthenticatorProvider).isAuthenticating;

  void _markBackground() {
    if (_systemPrompt) return;
    _backgroundedAt ??= DateTime.now();
  }

  void _onResume() {
    final settings = ref.read(settingsProvider).value;
    final since = _backgroundedAt;
    _backgroundedAt = null;
    var lock = _locked;
    if (!_systemPrompt &&
        settings != null &&
        settings.pinEnabled &&
        since != null &&
        DateTime.now().difference(since).inSeconds >=
            settings.lockTimeoutSeconds) {
      lock = true;
    }
    setState(() {
      _obscured = false;
      _locked = lock;
    });
    if (lock) unawaited(_unlock());
  }

  Future<void> _unlock() async {
    if (_authenticating) return;
    final reason = AppLocalizations.of(context).lockReason;
    _authenticating = true;
    try {
      final ok = await ref
          .read(deviceAuthenticatorProvider)
          .authenticate(reason);
      if (ok && mounted) setState(() => _locked = false);
    } finally {
      _authenticating = false;
      _backgroundedAt = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    if (!_decided) {
      final value = settings.value;
      if (value == null && !settings.hasError) {
        // Do not show any data before we know whether the lock is on.
        return const _Cover();
      }
      _decided = true;
      _locked = value?.pinEnabled ?? false;
      if (_locked) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
      }
    }
    if (settings.value?.pinEnabled == false && _locked) _locked = false;

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_locked)
          _LockScreen(onUnlock: _unlock)
        else if (_obscured)
          const _Cover(),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Icon(
          Icons.account_balance_wallet,
          size: 72,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _LockScreen extends StatelessWidget {
  const new({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock, size: 64, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(l10n.lockTitle, style: theme.textTheme.titleLarge),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('unlockButton'),
                  onPressed: onUnlock,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(l10n.lockUnlock),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

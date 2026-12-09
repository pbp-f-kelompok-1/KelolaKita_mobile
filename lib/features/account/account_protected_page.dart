import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_controller.dart';
import 'account_design.dart';
import 'account_profile.dart';

/// Keeps an open route tied to the account that opened it.
class AccountProtectedPage extends StatefulWidget {
  const AccountProtectedPage({
    super.key,
    required this.controller,
    required this.account,
    required this.title,
    required this.content,
    this.sensitive = false,
  });

  final AccountController controller;
  final AccountProfile account;
  final String title;
  final List<Widget> Function(BuildContext, AccountProfile, bool Function())
  content;
  final bool sensitive;

  @override
  State<AccountProtectedPage> createState() => _AccountProtectedPageState();
}

class _AccountProtectedPageState extends State<AccountProtectedPage> {
  bool _identityLost = false;
  bool _interrupted = false;
  bool _outcomeUnknown = false;

  AccountController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _observeSession();
    _controller.addListener(_sessionChanged);
  }

  void _observeSession() {
    final profile = _controller.profile;
    final status = _controller.authStatus;
    if (profile == null) {
      _interrupted = true;
      if (widget.sensitive && status == AuthStatus.unavailable) {
        _outcomeUnknown = true;
      }
    }
    if (status == AuthStatus.expired ||
        status == AuthStatus.guest ||
        (profile != null &&
            (profile.id != widget.account.id ||
                profile.username != widget.account.username))) {
      _identityLost = true;
    }
  }

  void _sessionChanged() => setState(_observeSession);

  // A controller notification can arrive before the next frame is rendered.
  bool _canUseSession() =>
      mounted &&
      !_identityLost &&
      _controller.hasVerifiedSession &&
      !(widget.sensitive && _interrupted);

  @override
  void dispose() {
    _controller.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _controller.profile;
    final unavailable = current == null && !_identityLost;
    final locked =
        _identityLost || current == null || (widget.sensitive && _interrupted);
    final mutating =
        widget.sensitive &&
        switch (_controller.operation) {
          AccountOperation.changePassword ||
          AccountOperation.deactivate => true,
          _ => false,
        };
    return PopScope(
      canPop: !mutating,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: !mutating,
        ),
        body: SafeArea(
          child: AccountLayout(
            form: true,
            children: locked
                ? [
                    AccountNotice(
                      _outcomeUnknown
                          ? 'Hasil tindakan belum diketahui. Pemeriksaan sesi tidak mengulangi permintaan.'
                          : _identityLost
                          ? 'Sesi akun ini telah berakhir. Kembali ke profil untuk melanjutkan.'
                          : 'Sesi belum dapat diverifikasi.',
                    ),
                    if (unavailable) ...[
                      const SizedBox(height: 16),
                      AccountAction(
                        'Periksa sesi',
                        icon: LucideIcons.refreshCw,
                        pending: _controller.busy,
                        onPressed: _controller.busy
                            ? null
                            : _controller.retrySession,
                      ),
                    ],
                    const SizedBox(height: 12),
                    AccountAction(
                      'Kembali',
                      secondary: true,
                      onPressed: mutating
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ]
                : widget.content(context, current, _canUseSession),
          ),
        ),
      ),
    );
  }
}

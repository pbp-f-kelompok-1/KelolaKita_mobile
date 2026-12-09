import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_controller.dart';
import 'account_design.dart';
import 'account_fields.dart';
import 'account_profile.dart';
import 'account_protected_page.dart';
import 'account_security_feedback.dart';

class AccountDeactivationPage extends StatelessWidget {
  const AccountDeactivationPage({
    super.key,
    required this.controller,
    required this.account,
  });

  final AccountController controller;
  final AccountProfile account;

  @override
  Widget build(BuildContext context) => AccountProtectedPage(
    controller: controller,
    account: account,
    title: 'Nonaktifkan akun',
    sensitive: true,
    content: (_, _, canUseSession) => [
      _DeactivationForm(controller: controller, canUseSession: canUseSession),
    ],
  );
}

class _DeactivationForm extends StatefulWidget {
  const _DeactivationForm({
    required this.controller,
    required this.canUseSession,
  });
  final AccountController controller;
  final bool Function() canUseSession;

  @override
  State<_DeactivationForm> createState() => _DeactivationFormState();
}

class _DeactivationFormState extends State<_DeactivationForm> {
  final _password = TextEditingController();
  AccountSecurityFeedback? _feedback;
  bool _confirmed = false;
  AccountController get _account => widget.controller;
  bool get _canSubmit =>
      _confirmed &&
      _password.text.isNotEmpty &&
      widget.canUseSession() &&
      !_account.busy;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    setState(() => _feedback = null);
    final success = await _account.deactivate(
      _password.text,
      confirmed: _confirmed,
    );
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    if (success && _account.authStatus == AuthStatus.guest) {
      _password.clear();
      showAccountSuccess(context, 'Akun berhasil dinonaktifkan.');
      Navigator.of(context).pop(true);
    } else if (widget.canUseSession()) {
      setState(() => _feedback = AccountSecurityFeedback(_account));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _account.operation == AccountOperation.deactivate;
    final danger = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ForestHero(
          compact: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ForestGlass(child: Icon(LucideIcons.shieldAlert, color: danger)),
              const SizedBox(height: 16),
              const AccountHeading('Sebelum menonaktifkan akun'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const AccountSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Akun menjadi tidak aktif. Sesi ini berakhir dan sesi lain kehilangan akses.',
              ),
              SizedBox(height: 12),
              Text('Profil, pengajuan, dan riwayat jadwal tetap tersimpan.'),
              SizedBox(height: 12),
              Text(
                'Pengajuan yang menunggu, jadwal hari ini atau setelahnya, serta jenis atau izin akun tertentu dapat menghalangi penonaktifan mandiri.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AccountSurface(
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AccountField(
                  name: 'current_password',
                  label: 'Kata sandi saat ini',
                  controller: _password,
                  password: true,
                  autofill: AutofillHints.password,
                  enabled: !_account.busy,
                  serverError: _feedback?.fields['current_password'],
                  onChanged: (_) => setState(() => _feedback = null),
                ),
                CheckboxListTile(
                  value: _confirmed,
                  onChanged: _account.busy
                      ? null
                      : (value) => setState(() {
                          _confirmed = value ?? false;
                          _feedback = null;
                        }),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: const Text(
                    'Saya memahami dampaknya dan ingin menonaktifkan akun ini.',
                  ),
                ),
                if (_feedback case final feedback?) ...[
                  const SizedBox(height: 12),
                  AccountNotice(feedback.fields['confirm'] ?? feedback.message),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        AccountAction(
          pending ? 'Menonaktifkan akun…' : 'Nonaktifkan akun',
          icon: LucideIcons.shieldAlert,
          destructive: true,
          pending: pending,
          onPressed: _canSubmit ? _submit : null,
        ),
        const SizedBox(height: 10),
        AccountAction(
          'Batal',
          secondary: true,
          onPressed: _account.busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

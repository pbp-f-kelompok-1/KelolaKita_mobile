import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_controller.dart';
import 'account_design.dart';
import 'account_fields.dart';
import 'account_profile.dart';
import 'account_protected_page.dart';
import 'account_security_feedback.dart';

class AccountPasswordPage extends StatelessWidget {
  const AccountPasswordPage({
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
    title: 'Ubah kata sandi',
    sensitive: true,
    content: (_, _, canUseSession) => [
      _PasswordForm(controller: controller, canUseSession: canUseSession),
    ],
  );
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm({required this.controller, required this.canUseSession});
  final AccountController controller;
  final bool Function() canUseSession;

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirmation = TextEditingController();
  final _nextFocus = FocusNode();
  final _confirmFocus = FocusNode();
  AccountSecurityFeedback? _feedback;

  AccountController get _account => widget.controller;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirmation.dispose();
    _nextFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_account.busy ||
        !widget.canUseSession() ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _feedback = null);
    final success = await _account.changePassword(
      _current.text,
      _next.text,
      _confirmation.text,
    );
    if (!mounted ||
        ModalRoute.isCurrentOf(context) != true ||
        !widget.canUseSession()) {
      return;
    }
    if (success) {
      _current.clear();
      _next.clear();
      _confirmation.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kata sandi berhasil diubah. Kamu tetap masuk.'),
        ),
      );
      Navigator.of(context).pop();
    } else {
      setState(() => _feedback = AccountSecurityFeedback(_account));
    }
  }

  Widget _field(
    String name,
    String label,
    TextEditingController input, {
    bool last = false,
    FocusNode? focus,
    FocusNode? nextFocus,
    String? help,
    String? Function(String)? compare,
  }) => AccountField(
    name: name,
    label: label,
    controller: input,
    password: true,
    enabled: !_account.busy,
    focusNode: focus,
    nextFocus: nextFocus,
    autofill: name == 'current_password'
        ? AutofillHints.password
        : AutofillHints.newPassword,
    help: help,
    onChanged: (_) {
      if (_feedback != null) setState(() => _feedback = null);
    },
    serverError: _feedback?.fields[name],
    onSubmit: last ? _submit : null,
    validator: (value) =>
        validateAccountField(value, label: label, password: true) ??
        compare?.call(value!),
  );

  @override
  Widget build(BuildContext context) {
    final pending = _account.operation == AccountOperation.changePassword;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ForestHero(
          compact: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ForestGlass(
                child: Icon(LucideIcons.keyRound, color: accountSage),
              ),
              SizedBox(height: 16),
              AccountHeading(
                'Perbarui kata sandi',
                subtitle: 'Setelah diubah, perangkat lain perlu masuk kembali.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AccountSurface(
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field(
                    'current_password',
                    'Kata sandi saat ini',
                    _current,
                    nextFocus: _nextFocus,
                  ),
                  _field(
                    'new_password',
                    'Kata sandi baru',
                    _next,
                    focus: _nextFocus,
                    nextFocus: _confirmFocus,
                    help: 'Gunakan minimal 8 karakter. Hindari kata sandi umum, angka saja, atau yang mirip dengan informasi akunmu.',
                    compare: (value) => value == _current.text
                        ? 'Gunakan kata sandi yang berbeda dari kata sandi saat ini.'
                        : null,
                  ),
                  _field(
                    'new_password_confirmation',
                    'Konfirmasi kata sandi baru',
                    _confirmation,
                    focus: _confirmFocus,
                    last: true,
                    compare: (value) => value != _next.text
                        ? 'Konfirmasi tidak cocok dengan kata sandi baru.'
                        : null,
                  ),
                  if (_feedback case final feedback?) ...[
                    AccountNotice(feedback.message),
                    const SizedBox(height: 14),
                  ],
                  AccountAction(
                    pending ? 'Mengubah kata sandi…' : 'Simpan kata sandi',
                    icon: LucideIcons.check,
                    pending: pending,
                    onPressed: _account.busy ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

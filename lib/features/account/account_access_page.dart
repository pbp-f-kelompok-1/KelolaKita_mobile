import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_controller.dart';
import 'account_design.dart';
import 'account_fields.dart';

enum AccountAccess { login, register }

class AccountAccessPage extends StatefulWidget {
  const AccountAccessPage({
    super.key,
    required this.controller,
    required this.mode,
  });
  final AccountController controller;
  final AccountAccess mode;

  @override
  State<AccountAccessPage> createState() => _AccountAccessPageState();
}

class _AccountAccessPageState extends State<AccountAccessPage> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  final _serverErrors = <String, String>{};
  String? _message;
  bool _remember = false;
  bool _submitting = false;

  bool get _login => widget.mode == AccountAccess.login;
  AccountController get _account => widget.controller;

  @override
  void initState() {
    super.initState();
    for (final field in [
      'username',
      'password1',
      if (!_login) ...['first_name', 'last_name', 'email', 'password2'],
    ]) {
      _fields[field] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting ||
        _account.busy ||
        _account.authStatus == AuthStatus.unavailable)
      return;
    setState(() {
      _serverErrors.clear();
      _message = null;
    });
    // forceErrorText is updated by the next build; use current local validation
    // when a user changes an invalid field through autofill or the keyboard.
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final fields = {
      for (final entry in _fields.entries)
        entry.key: entry.key.startsWith('password')
            ? entry.value.text
            : entry.value.text.trim(),
    };
    final confirmed = _login
        ? await _account.login(
            fields['username']!,
            fields['password1']!,
            rememberMe: _remember,
          )
        : await _account.register(fields);
    if (!mounted) return;
    if (_account.hasVerifiedSession) {
      if (confirmed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_login ? 'Berhasil masuk.' : 'Akun berhasil dibuat.'),
          ),
        );
      }
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _submitting = false;
      for (final entry in _account.fieldErrors.entries) {
        final key = switch (entry.key) {
          'password' => 'password1',
          'password_confirmation' => 'password2',
          _ => entry.key,
        };
        if (_fields.containsKey(key)) {
          _serverErrors[key] = accountFieldFeedback(entry.key, entry.value);
        }
      }
      _message = switch (_account.lastFailure?.code) {
        'invalid_credentials' => 'Nama pengguna atau kata sandi salah.',
        _ when _serverErrors.isNotEmpty => 'Periksa isian yang ditandai.',
        _ => _account.error,
      };
    });
  }

  Future<void> _retry() async {
    if (_account.busy) return;
    await _account.retrySession();
    if (!mounted) return;
    if (_account.hasVerifiedSession) {
      Navigator.of(context).pop();
    } else {
      setState(() => _message = _account.error);
    }
  }

  Widget _field(
    String key,
    String label, {
    required bool enabled,
    String? autofill,
    TextInputType? keyboard,
    int? limit,
    bool password = false,
    bool last = false,
    String? help,
  }) => AccountField(
    name: key,
    label: label,
    controller: _fields[key]!,
    autofill: autofill,
    enabled: enabled,
    keyboard: keyboard,
    password: password,
    help: help,
    serverError: _serverErrors[key],
    onChanged: (_) {
      if (_serverErrors.containsKey(key)) {
        setState(() => _serverErrors.remove(key));
      }
    },
    onSubmit: last ? _submit : null,
    validator: (value) {
      final basic = validateAccountField(
        value,
        label: label,
        password: password,
        limit: limit,
      );
      if (basic != null) return basic;
      if (key == 'password2' && value != _fields['password1']!.text) {
        return 'Konfirmasi kata sandi tidak cocok.';
      }
      return null;
    },
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _account,
    builder: (context, _) {
      final busy = _account.busy || _submitting;
      final unavailable = _account.authStatus == AuthStatus.unavailable;
      final enabled = !busy && !unavailable;
      final theme = Theme.of(context);
      return PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(
            title: Text(_login ? 'Masuk' : 'Daftar'),
            automaticallyImplyLeading: !busy,
          ),
          body: SafeArea(
            child: AccountLayout(
              form: true,
              children: [
                ForestHero(
                  compact: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        LucideIcons.sprout,
                        color: accountSage,
                        size: 25,
                      ),
                      const SizedBox(height: 14),
                      AccountHeading(
                        _login
                            ? 'Selamat datang kembali'
                            : 'Mulai perjalananmu',
                        subtitle: _login ? 'Masuk untuk membuka profilmu.' : 'Buat akun untuk menyimpan profil dan melihat poinmu.',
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
                          if (!_login) ...[
                            const AccountHeading('Informasi pribadi'),
                            const SizedBox(height: 16),
                            _field(
                              'first_name',
                              'Nama depan',
                              enabled: enabled,
                              autofill: AutofillHints.givenName,
                              limit: 150,
                            ),
                            _field(
                              'last_name',
                              'Nama belakang',
                              enabled: enabled,
                              autofill: AutofillHints.familyName,
                              limit: 150,
                            ),
                            _field(
                              'email',
                              'Alamat email',
                              enabled: enabled,
                              autofill: AutofillHints.email,
                              limit: 254,
                              keyboard: TextInputType.emailAddress,
                            ),
                            const Divider(height: 30),
                            const AccountHeading('Akses akun'),
                            const SizedBox(height: 16),
                          ],
                          _field(
                            'username',
                            'Nama pengguna',
                            enabled: enabled,
                            limit: 150,
                            autofill: _login
                                ? AutofillHints.username
                                : AutofillHints.newUsername,
                          ),
                          _field(
                            'password1',
                            'Kata sandi',
                            enabled: enabled,
                            password: true,
                            last: _login,
                            help: _login ? null : 'Gunakan minimal 8 karakter. Hindari kata sandi umum, angka saja, atau informasi pribadi.',
                            autofill: _login
                                ? AutofillHints.password
                                : AutofillHints.newPassword,
                          ),
                          if (_login)
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text('Ingat sesi di perangkat ini'),
                              value: _remember,
                              onChanged: enabled
                                  ? (value) =>
                                        setState(() => _remember = value!)
                                  : null,
                            )
                          else
                            _field(
                              'password2',
                              'Konfirmasi kata sandi',
                              enabled: enabled,
                              password: true,
                              last: true,
                              autofill: AutofillHints.newPassword,
                            ),
                          if (_message != null || unavailable) ...[
                            const SizedBox(height: 8),
                            AccountNotice(
                              _message ?? 'Sesi belum dapat diverifikasi.',
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (unavailable)
                            AccountAction(
                              'Periksa sesi',
                              icon: LucideIcons.refreshCw,
                              onPressed: busy ? null : _retry,
                            )
                          else
                            AccountAction(
                              _submitting
                                  ? (_login ? 'Sedang masuk…' : 'Membuat akun…')
                                  : (_login
                                        ? 'Masuk ke KelolaKita'
                                        : 'Buat akun KelolaKita'),
                              onPressed: enabled ? _submit : null,
                              pending: _submitting,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: busy || unavailable
                      ? null
                      : () => Navigator.of(context).pushReplacement<void, void>(
                          MaterialPageRoute(
                            builder: (_) => AccountAccessPage(
                              controller: _account,
                              mode: _login
                                  ? AccountAccess.register
                                  : AccountAccess.login,
                            ),
                          ),
                        ),
                  child: Text(
                    _login
                        ? 'Belum punya akun? Daftar'
                        : 'Sudah punya akun? Masuk',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

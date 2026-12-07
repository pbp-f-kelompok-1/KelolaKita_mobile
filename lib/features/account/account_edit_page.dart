import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_controller.dart';
import 'account_design.dart';
import 'account_fields.dart';
import 'account_overview.dart' show accountAvatarUri;
import 'account_profile.dart';

class AccountEditPage extends StatefulWidget {
  const AccountEditPage({
    super.key,
    required this.controller,
    required this.profile,
  });
  final AccountController controller;
  final AccountProfile profile;

  @override
  State<AccountEditPage> createState() => _AccountEditPageState();
}

class _AccountEditPageState extends State<AccountEditPage> {
  final _form = GlobalKey<FormState>();
  late final Map<String, String> _initial = widget.profile.editableFields;
  late final Map<String, TextEditingController> _fields = _initial.map(
    (field, value) => MapEntry(field, TextEditingController(text: value)),
  );
  final _errors = <String, String>{};
  bool _invalidated = false;
  bool _saving = false;
  bool _asking = false;
  String? _message;

  AccountController get _account => widget.controller;
  bool get _sameAccount {
    final profile = _account.profile;
    return !_invalidated &&
        profile != null &&
        profile.id == widget.profile.id &&
        profile.username == widget.profile.username;
  }

  Map<String, String> get _changed => {
    for (final field in _fields.entries)
      if (field.value.text.trim() != _initial[field.key]!.trim())
        field.key: field.value.text.trim(),
  };

  @override
  void initState() {
    super.initState();
    _account.addListener(_accountChanged);
  }

  void _accountChanged() {
    final state = _account.authStatus;
    if (!_invalidated &&
        (state == AuthStatus.expired ||
            state == AuthStatus.guest ||
            (state == AuthStatus.authenticated && !_sameAccount))) {
      for (final field in _fields.values) {
        field.clear();
      }
      _errors.clear();
      _message = null;
      _invalidated = true;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _account.removeListener(_accountChanged);
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _back() async {
    if (_saving || _asking) return;
    final navigator = Navigator.of(context);
    if (_invalidated || _changed.isEmpty) {
      navigator.pop();
      return;
    }
    _asking = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Perubahan pada profil belum disimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut mengedit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buang perubahan'),
          ),
        ],
      ),
    );
    _asking = false;
    if (mounted && discard == true && ModalRoute.isCurrentOf(context) == true) {
      navigator.pop();
    }
  }

  Future<void> _save() async {
    if (_saving || _account.busy || !_sameAccount || _changed.isEmpty) return;
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final patch = ProfilePatch(_changed);
    setState(() {
      _saving = true;
      _message = null;
      _errors.clear();
    });
    final confirmed = await _account.update(patch.fields);
    if (!mounted) return;
    if (confirmed && _sameAccount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      if (_invalidated) return;
      for (final field in _account.fieldErrors.entries) {
        if (_fields.containsKey(field.key)) {
          _errors[field.key] = accountFieldFeedback(field.key, field.value);
        }
      }
      _message = _errors.isEmpty
          ? _account.error
          : 'Periksa isian yang ditandai.';
    });
  }

  Future<void> _retry() async {
    await _account.retrySession();
    if (mounted && _sameAccount) {
      final draft = _changed;
      final latest = _account.profile!.editableFields;
      setState(() {
        for (final field in latest.entries) {
          _initial[field.key] = field.value;
          if (!draft.containsKey(field.key)) {
            _fields[field.key]!.text = field.value;
          }
        }
        _message = _changed.isEmpty
            ? 'Profil telah diperiksa. Tidak ada perubahan yang perlu disimpan.'
            : 'Sesi aktif. Periksa kembali perubahan sebelum menyimpan.';
      });
    }
  }

  Widget _field(
    String key,
    String label, {
    bool optional = false,
    int? limit,
    int lines = 1,
    String? autofill,
    TextInputType? keyboard,
    String? help,
  }) => AccountField(
    name: key,
    label: label,
    controller: _fields[key]!,
    enabled: !_saving && !_account.busy,
    lines: lines,
    keyboard: keyboard,
    autofill: autofill,
    help: help,
    serverError: _errors[key],
    onChanged: (_) => setState(() => _errors.remove(key)),
    validator: (input) {
      if (!_changed.containsKey(key)) return null;
      final basic = validateAccountField(
        input,
        label: label,
        optional: optional,
        limit: limit,
      );
      if (basic != null) return basic;
      if (key == 'avatar_url' &&
          input!.trim().isNotEmpty &&
          accountAvatarUri(input.trim()) == null) {
        return 'Gunakan URL HTTP atau HTTPS yang valid.';
      }
      return null;
    },
  );

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_saving && (_invalidated || _changed.isEmpty),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Edit profil'),
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: !_saving,
      ),
      body: SafeArea(
        child: AccountLayout(
          form: true,
          children: _sameAccount
              ? [
                  ForestHero(
                    compact: true,
                    child: AccountHeading(
                      'Informasi pribadi',
                      subtitle:
                          '@${widget.profile.username} · Nama pengguna tetap',
                    ),
                  ),
                  const SizedBox(height: 16),
                  AccountSurface(
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _field(
                            'first_name',
                            'Nama depan',
                            limit: 150,
                            autofill: AutofillHints.givenName,
                          ),
                          _field(
                            'last_name',
                            'Nama belakang',
                            limit: 150,
                            autofill: AutofillHints.familyName,
                          ),
                          _field(
                            'email',
                            'Alamat email',
                            limit: 254,
                            keyboard: TextInputType.emailAddress,
                            autofill: AutofillHints.email,
                          ),
                          const Divider(height: 32),
                          const AccountHeading(
                            'Detail tambahan',
                            subtitle: 'Isian ini boleh dikosongkan.',
                          ),
                          const SizedBox(height: 16),
                          _field(
                            'phone_number',
                            'Nomor telepon',
                            limit: 20,
                            optional: true,
                            keyboard: TextInputType.phone,
                            autofill: AutofillHints.telephoneNumber,
                          ),
                          _field(
                            'address',
                            'Alamat utama',
                            optional: true,
                            lines: 3,
                            autofill: AutofillHints.fullStreetAddress,
                          ),
                          _field(
                            'avatar_url',
                            'URL foto profil',
                            limit: 200,
                            optional: true,
                            keyboard: TextInputType.url,
                            help: 'Gunakan tautan gambar HTTP atau HTTPS.',
                          ),
                          if (_message != null) ...[
                            AccountNotice(_message!),
                            const SizedBox(height: 16),
                          ],
                          AccountAction(
                            _saving ? 'Menyimpan profil…' : 'Simpan perubahan',
                            icon: LucideIcons.check,
                            onPressed: _changed.isEmpty || _account.busy
                                ? null
                                : _save,
                            pending: _saving,
                          ),
                        ],
                      ),
                    ),
                  ),
                ]
              : [
                  AccountNotice(
                    _invalidated
                        ? 'Sesi berubah. Buka kembali profil untuk mengedit.'
                        : _account.error ?? 'Sesi sedang diperiksa.',
                  ),
                  const SizedBox(height: 16),
                  if (!_invalidated)
                    AccountAction(
                      'Periksa sesi',
                      icon: LucideIcons.refreshCw,
                      onPressed: _account.busy ? null : _retry,
                    )
                  else
                    AccountAction('Kembali ke profil', onPressed: _back),
                ],
        ),
      ),
    ),
  );
}

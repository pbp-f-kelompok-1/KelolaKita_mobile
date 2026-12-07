import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../account/account_controller.dart';
import '../education_api.dart';
import '../education_models.dart';
import '../education_theme.dart';
import 'education_widgets.dart';

Future<bool> showStaffLoginSheet(
  BuildContext context,
  EducationApi api, {
  AccountController? accountController,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: EduColors.surface,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(EduRadii.card)),
    ),
    builder: (_) =>
        _StaffLoginSheet(api: api, accountController: accountController),
  );
  return result == true;
}

class _StaffLoginSheet extends StatefulWidget {
  const _StaffLoginSheet({required this.api, this.accountController});

  final EducationApi api;
  final AccountController? accountController;

  @override
  State<_StaffLoginSheet> createState() => _StaffLoginSheetState();
}

class _StaffLoginSheetState extends State<_StaffLoginSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final account = widget.accountController;
      late final StaffSessionStatus status;
      if (account != null) {
        final loggedIn = await account.login(
          _usernameController.text.trim(),
          _passwordController.text,
          rememberMe: true,
        );
        if (!loggedIn) {
          if (!mounted) return;
          setState(() {
            _submitting = false;
            _errorMessage =
                account.error ?? 'Nama pengguna atau kata sandi belum sesuai.';
          });
          return;
        }
        status = await widget.api.checkStaffStatus();
      } else {
        status = await widget.api.staffLogin(
          _usernameController.text,
          _passwordController.text,
        );
      }
      if (!status.isStaff) {
        try {
          await (account != null ? account.logout() : widget.api.staffLogout());
        } catch (_) {
          // Abaikan kesalahan logout jika sesi ditolak sebagai non-staff.
        }
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _errorMessage =
              'Akun @${status.username} bukan pengelola aktif KelolaKita.';
        });
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = 'Gagal menghubungi server login KelolaKita.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: EduColors.line,
                      borderRadius: BorderRadius.circular(EduRadii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Masuk pengelola edukasi',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: EduColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Gunakan akun pengelola (staff aktif) untuk menambah, mengubah, atau menghapus konten edukasi.',
                  style: TextStyle(
                    fontSize: 13,
                    color: EduColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: EduColors.dangerSoft,
                      borderRadius: BorderRadius.circular(EduRadii.inner),
                      border: Border.all(
                        color: EduColors.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: EduColors.danger,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _usernameController,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Nama pengguna'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Nama pengguna wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(color: EduColors.text),
                  onFieldSubmitted: (_) => _submitting ? null : _submit(),
                  decoration: eduInputDecoration('Kata sandi').copyWith(
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      icon: Icon(
                        _obscurePassword
                            ? LucideIcons.eye
                            : LucideIcons.eyeOff,
                        color: EduColors.muted,
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Kata sandi wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: eduPrimaryButtonStyle(),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: EduColors.onAccent,
                          ),
                        )
                      : const Text('Masuk sebagai pengelola'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

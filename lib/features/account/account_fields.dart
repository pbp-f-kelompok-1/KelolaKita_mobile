import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class AccountField extends StatefulWidget {
  const AccountField({
    super.key,
    required this.name,
    required this.label,
    required this.controller,
    this.onChanged,
    this.validator,
    this.serverError,
    this.enabled = true,
    this.password = false,
    this.keyboard,
    this.autofill,
    this.lines = 1,
    this.onSubmit,
    this.help,
    this.focusNode,
    this.nextFocus,
  });

  final String name;
  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final String? serverError;
  final bool enabled;
  final bool password;
  final TextInputType? keyboard;
  final String? autofill;
  final int lines;
  final VoidCallback? onSubmit;
  final String? help;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  bool _hidden = true;

  @override
  void didUpdateWidget(AccountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _hidden = true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fieldOutline = MediaQuery.highContrastOf(context)
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF687D6E);
    final fieldLabel = widget.label.toLowerCase();
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(widget.label, style: theme.textTheme.labelLarge),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: widget.label,
            child: TextFormField(
              key: ValueKey(widget.name),
              controller: widget.controller,
              focusNode: widget.focusNode,
              onEditingComplete: widget.nextFocus?.requestFocus,
              enabled: widget.enabled,
              obscureText: widget.password && _hidden,
              autocorrect: !widget.password,
              enableSuggestions: !widget.password,
              keyboardType: widget.keyboard,
              textInputAction: widget.lines > 1
                  ? TextInputAction.newline
                  : widget.onSubmit == null
                  ? TextInputAction.next
                  : TextInputAction.done,
              onFieldSubmitted: widget.onSubmit == null
                  ? null
                  : (_) => widget.onSubmit!(),
              maxLines: widget.lines,
              autofillHints: widget.autofill == null
                  ? null
                  : [widget.autofill!],
              forceErrorText: widget.serverError,
              validator: widget.validator,
              onChanged: widget.onChanged,
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.colorScheme.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                border: border(fieldOutline),
                enabledBorder: border(fieldOutline),
                focusedBorder: border(theme.colorScheme.primary, 2),
                errorMaxLines: 6,
                suffixIcon: widget.password
                    ? IconButton(
                        tooltip: _hidden
                            ? 'Tampilkan $fieldLabel'
                            : 'Sembunyikan $fieldLabel',
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.standard,
                        ),
                        onPressed: widget.enabled
                            ? () => setState(() => _hidden = !_hidden)
                            : null,
                        icon: Icon(
                          _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                          size: 20,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          if (widget.help != null) ...[
            const SizedBox(height: 6),
            Text(
              widget.help!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String? validateAccountField(
  String? input, {
  required String label,
  bool optional = false,
  bool password = false,
  int? limit,
}) {
  final value = password ? (input ?? '') : (input ?? '').trim();
  if (!optional && value.isEmpty) return '$label wajib diisi.';
  if (limit != null && value.runes.length > limit) {
    return '$label maksimal $limit karakter.';
  }
  return null;
}

String accountFieldFeedback(String field, List<String> messages) {
  if (messages.any((message) {
    final lower = message.toLowerCase();
    return lower.contains('already') || lower.contains('sudah digunakan');
  })) {
    if (field == 'username') return 'Nama pengguna sudah digunakan.';
    if (field == 'email') return 'Alamat email sudah digunakan.';
  }
  if (field == 'email') return 'Periksa kembali alamat email.';
  if (field == 'password') {
    return 'Gunakan kata sandi yang lebih kuat dan berbeda dari informasi akunmu.';
  }
  return switch (field) {
    'password_confirmation' => 'Konfirmasi kata sandi tidak cocok.',
    'username' => 'Gunakan huruf, angka, atau simbol @ . + - _.',
    'avatar_url' => 'Masukkan URL foto yang valid (HTTP atau HTTPS).',
    _ => 'Periksa kembali isian ini.',
  };
}

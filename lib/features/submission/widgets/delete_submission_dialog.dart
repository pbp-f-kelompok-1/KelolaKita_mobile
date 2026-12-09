import 'package:flutter/material.dart';

Future<bool?> showDeleteSubmissionDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    builder: (_) => const DeleteSubmissionDialog(),
  );
}

class DeleteSubmissionDialog extends StatelessWidget {
  const DeleteSubmissionDialog({super.key});

  // Warna permukaan & tombol sesuai desain Hapus.svg & palet gelap aplikasi
  static const Color _dialogSurfaceColor = Color(0xFF141D17);
  static const Color _bodyTextColor = Color(0xFF9AA89E);
  static const Color _deleteButtonBg = Color(0xFF472521);
  static const Color _deleteButtonText = Color(0xFFE5A49B);
  static const Color _cancelButtonBg = Color(0xFF1B2720);
  static const Color _cancelButtonBorder = Color(0xFF2D3E33);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Dialog(
      backgroundColor: _dialogSurfaceColor,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Hapus pengajuan?',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Pengajuan ini akan dihapus. Tindakan tidak dapat dibatalkan.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: _bodyTextColor,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: _deleteButtonBg,
                  foregroundColor: _deleteButtonText,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Hapus pengajuan',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  backgroundColor: _cancelButtonBg,
                  foregroundColor: colors.onSurface,
                  side: const BorderSide(
                    color: _cancelButtonBorder,
                    width: 1,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Kembali',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
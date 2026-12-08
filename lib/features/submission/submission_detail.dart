import 'dart:typed_data';
import 'package:flutter/material.dart';

import 'submission_edit.dart';

class SubmissionDetail extends StatelessWidget {
  const SubmissionDetail({
    super.key,
    required this.code,
    required this.dateText,
    required this.itemName,
    required this.category,
    required this.conditionSummary,
    required this.description,
    this.statusLabel = 'Menunggu pemeriksaan',
    this.isPending = true,
    this.submittedAtText = '18 Nov · 09.41',
    this.imageBytes,
    this.imageUrl,
    this.onDelete,
    this.onEdit,
  });

  final String code;
  final String dateText;
  final String itemName;
  final String category;
  final String conditionSummary;
  final String description;
  final String statusLabel;
  final bool isPending;
  final String submittedAtText;
  final Uint8List? imageBytes;
  final String? imageUrl;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  // Warna semantik badge status & tombol destruktif sesuai desain
  static const Color _pendingBadgeBg = Color(0xFF2B311E);
  static const Color _pendingBadgeText = Color(0xFFD6CE7A);
  static const Color _acceptedBadgeBg = Color(0xFF283A2C);
  static const Color _acceptedBadgeText = Color(0xFF8DD89A);

  static const Color _deleteButtonBg = Color(0xFF472521);
  static const Color _deleteButtonText = Color(0xFFE5A49B);
  static const Color _outlineBorderColor = Color(0xFF3E4E43);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            // === Header ===
            Row(
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Detail pengajuan',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$code · $dateText',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // === Pratinjau Foto Barang ===
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                height: 196,
                width: double.infinity,
                color: const Color(0xFF1A251F),
                child: _buildPhotoPreview(colors),
              ),
            ),

            const SizedBox(height: 20),

            // === Pill Badge Status ("Menunggu pemeriksaan") ===
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isPending ? _pendingBadgeBg : _acceptedBadgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: isPending ? _pendingBadgeText : _acceptedBadgeText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // === Judul Barang ===
            Text(
              itemName,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),

            const SizedBox(height: 20),

            // === Kartu Kategori & Kondisi ===
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      conditionSummary,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // === Deskripsi Barang ===
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.9),
                height: 1.45,
              ),
            ),

            const SizedBox(height: 20),

            // === Kartu Stepper Riwayat Status ===
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _DetailStepRow(
                      isCompleted: true,
                      title: 'Pengajuan terkirim',
                      subtitle: submittedAtText,
                    ),
                    const SizedBox(height: 20),
                    _DetailStepRow(
                      isCompleted: !isPending,
                      title: isPending
                          ? 'Menunggu pemeriksaan'
                          : 'Pemeriksaan selesai',
                      subtitle: isPending
                          ? 'Status akan diperbarui oleh petugas'
                          : 'Barang telah diperiksa petugas',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // === Tombol Hapus Pengajuan ===
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: onDelete ?? () => _showDeleteDialog(context),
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

            // === Tombol Edit Pengajuan ===
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: onEdit ??
                  () async {
                    final updated = await Navigator.of(context).push<SubmissionEditResult>(
                      MaterialPageRoute<SubmissionEditResult>(
                        builder: (_) => SubmissionEdit(
                          initialName: itemName,
                          initialCategory: category,
                          initialCondition: conditionSummary,
                          initialDescription: description,
                        ),
                      ),
                    );

                    if (updated != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Perubahan pengajuan disimpan.')),
                      );
                    }
                  },
                style: OutlinedButton.styleFrom(
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.onSurface,
                  side: const BorderSide(
                    color: _outlineBorderColor,
                    width: 1,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Edit pengajuan',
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

  Widget _buildPhotoPreview(ColorScheme colors) {
    if (imageBytes != null) {
      return Image.memory(imageBytes!, fit: BoxFit.cover);
    }
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _photoPlaceholder(colors),
      );
    }
    return _photoPlaceholder(colors);
  }

  Widget _photoPlaceholder(ColorScheme colors) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1D2C22),
            Color(0xFF131D17),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chair_alt_outlined,
              size: 48,
              color: colors.onSecondaryContainer.withValues(alpha: 0.8),
            ),
            const SizedBox(height: 8),
            Text(
              'Foto barang pengajuan',
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context) async {
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A251F),
        title: Text(
          'Hapus pengajuan?',
          style: TextStyle(color: colors.onSurface),
        ),
        content: Text(
          'Pengajuan "$itemName" akan dihapus secara permanen.',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Batal',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: _deleteButtonText),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      Navigator.of(context).maybePop();
    }
  }
}

class _DetailStepRow extends StatelessWidget {
  const _DetailStepRow({
    required this.isCompleted,
    required this.title,
    required this.subtitle,
  });

  final bool isCompleted;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isCompleted
                ? colors.secondaryContainer
                : Colors.transparent,
            shape: BoxShape.circle,
            border: isCompleted
                ? null
                : Border.all(
                    color: SubmissionDetail._outlineBorderColor,
                    width: 1.5,
                  ),
          ),
          child: isCompleted
              ? Icon(
                  Icons.check,
                  size: 18,
                  color: colors.onSurface,
                )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
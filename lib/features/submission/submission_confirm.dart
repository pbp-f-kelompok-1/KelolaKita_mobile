import 'dart:typed_data';
import 'package:flutter/material.dart';

import 'submission_success.dart';

class SubmissionConfirm extends StatelessWidget {
  const SubmissionConfirm({
    super.key,
    required this.itemName,
    required this.category,
    required this.condition,
    required this.description,
    this.imageBytes,
    this.imageUrl,
  });

  final String itemName;
  final String category;
  final String condition;
  final String description;
  final Uint8List? imageBytes;
  final String? imageUrl;

  // Warna pill status "Siap dikirim" sesuai desain
  static const Color _badgeBgColor = Color(0xFF283A2C);
  static const Color _badgeTextColor = Color(0xFF8DD89A);
  static const Color _outlineBorderColor = Color(0xFF3E4E43);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final displayTitle = itemName.trim().isEmpty
        ? 'Meja belajar kayu'
        : itemName.trim();
    final displayCategory = category.trim().isEmpty
        ? 'Perabot rumah tangga'
        : category.trim();
    final displayCondition = condition.trim().isEmpty
        ? 'Layak pakai'
        : condition.trim();
    final displayDescription = description.trim().isEmpty
        ? 'Meja kayu kokoh dengan goresan kecil. Semua bagian masih lengkap.'
        : description.trim();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // === Area Konten Utama ===
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  // Header dengan tombol kembali bulat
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
                              'Tinjau pengajuan',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Konfirmasi · Langkah 2 dari 2',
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

                  // Pratinjau Foto Barang
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      height: 196,
                      width: double.infinity,
                      color: const Color(0xFF1A251F),
                      child: _buildPhotoPreview(colors),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Kartu Ringkasan Detail Barang
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Badge "Siap dikirim"
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: const BoxDecoration(
                              color: _badgeBgColor,
                              borderRadius: BorderRadius.all(
                                Radius.circular(20),
                              ),
                            ),
                            child: const Text(
                              'Siap dikirim',
                              style: TextStyle(
                                color: _badgeTextColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Nama Barang
                          Text(
                            displayTitle,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Kategori · Kondisi
                          Text(
                            '$displayCategory · $displayCondition',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Deskripsi
                          Text(
                            displayDescription,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.9),
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Teks Keterangan Pemeriksaan
                  Text(
                    'Setelah dikirim, petugas akan memeriksa kondisi barang.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tombol Sekunder: Ubah informasi barang
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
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
                        'Ubah informasi barang',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // === Tombol CTA Bawah ("Kirim pengajuan") ===
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: () {
                    // TODO: Kirim data pengajuan (POST ke API Django)
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => SubmissionSuccess(
                          itemName: displayTitle,
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Kirim pengajuan',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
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
              'Pratinjau foto barang',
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
}
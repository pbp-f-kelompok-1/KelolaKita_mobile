import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../account/account_controller.dart';
import '../account/account_profile.dart';
import 'services/api_client.dart';
import 'services/submission_account_service.dart';
import 'submission_edit.dart';
import 'widgets/delete_submission_dialog.dart';

class SubmissionDetail extends StatefulWidget {
  const SubmissionDetail({
    super.key,
    required this.code,
    this.submissionId,
    this.apiClient,
    this.accountController,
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
    this.onUpdated,
  });

  final String code;
  final String? submissionId;
  final ApiClient? apiClient;
  final AccountController? accountController;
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
  final VoidCallback? onUpdated;

  @override
  State<SubmissionDetail> createState() => _SubmissionDetailState();
}

class _SubmissionDetailState extends State<SubmissionDetail> {
  late String itemName;
  late String category;
  late String conditionSummary;
  late String description;
  bool _isDeleting = false;
  bool _isSaving = false;

  String get code => widget.code;
  String get dateText => widget.dateText;
  String get statusLabel => widget.statusLabel;
  bool get isPending => widget.isPending;
  String get submittedAtText => widget.submittedAtText;
  Uint8List? get imageBytes => widget.imageBytes;
  String? get imageUrl => widget.imageUrl;
  VoidCallback? get onDelete => widget.onDelete;
  VoidCallback? get onEdit => widget.onEdit;
  VoidCallback? get onUpdated => widget.onUpdated;

  @override
  void initState() {
    super.initState();
    itemName = widget.itemName;
    category = widget.category;
    conditionSummary = widget.conditionSummary;
    description = widget.description;
  }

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
                    child: Icon(Icons.arrow_back, color: colors.onSurface),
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
            // Catatan opsional: bila kosong tampilkan label netral. Label ini
            // hanya tampilan; nilai `description` tetap kosong untuk form edit.
            Text(
              description.trim().isEmpty
                  ? 'Tidak ada catatan tambahan.'
                  : description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: description.trim().isEmpty
                    ? colors.onSurfaceVariant
                    : colors.onSurface.withValues(alpha: 0.9),
                fontStyle: description.trim().isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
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
                onPressed: isPending && !_isDeleting && !_isSaving
                    ? _deleteSubmission
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: _deleteButtonBg,
                  foregroundColor: _deleteButtonText,
                  shape: const StadiumBorder(),
                ),
                child: _isDeleting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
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
                onPressed: isPending && !_isDeleting && !_isSaving
                    ? _editSubmission
                    : null,
                style: OutlinedButton.styleFrom(
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.onSurface,
                  side: const BorderSide(color: _outlineBorderColor, width: 1),
                  shape: const StadiumBorder(),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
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

  Future<bool> _ensureSession() async {
    final result = await SubmissionAccountService.ensureVerified(
      context: context,
      controller: widget.accountController,
    );
    if (!mounted) return false;
    if (result == SubmissionSessionStatus.verified) return true;
    if (result != SubmissionSessionStatus.cancelled) {
      _showMessage(
        result == SubmissionSessionStatus.busy
            ? 'Akun sedang memproses permintaan lain.'
            : result == SubmissionSessionStatus.unavailable
            ? 'Sesi akun belum dapat diverifikasi. Coba lagi.'
            : 'Masuk ke akun terlebih dahulu untuk melanjutkan.',
      );
    }
    return false;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _httpFailureMessage(int statusCode, String action) {
    if (statusCode == 400) {
      return 'Data pengajuan tidak valid. Periksa kembali isian.';
    }
    if (statusCode == 403) {
      return 'Tidak memiliki izin untuk $action. Pengajuan mungkin sudah diproses.';
    }
    if (statusCode == 404) return 'Pengajuan tidak ditemukan.';
    return 'Gagal $action (HTTP $statusCode).';
  }

  Future<void> _deleteSubmission() async {
    final confirmed = await showDeleteSubmissionDialog(context);
    if (confirmed != true || !mounted) return;

    if (onDelete != null) {
      onDelete!();
      Navigator.of(context).pop(true);
      return;
    }

    final client = widget.apiClient;
    final id = widget.submissionId;
    final controller = widget.accountController;
    if (client == null || id == null || controller == null) {
      _showMessage('Fitur hapus belum terhubung ke layanan pengajuan.');
      return;
    }

    setState(() => _isDeleting = true);
    try {
      if (!await _ensureSession()) return;
      final response = await client.deletePenangananWithSession(
        transport: controller.api.transport,
        id: id,
      );
      if (response.statusCode != 204) {
        _showMessage(_httpFailureMessage(response.statusCode, 'menghapus'));
        return;
      }
      if (mounted) Navigator.of(context).pop(true);
    } on AccountException catch (error) {
      if (mounted) _showMessage('Gagal menghapus pengajuan: $error');
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _editSubmission() async {
    if (onEdit != null) {
      onEdit!();
      return;
    }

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
    if (updated == null || !mounted) return;

    final client = widget.apiClient;
    final id = widget.submissionId;
    final controller = widget.accountController;
    if (client == null || id == null || controller == null) {
      _showMessage('Fitur edit belum terhubung ke layanan pengajuan.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (!await _ensureSession()) return;
      final response = await client.patchPenangananWithSession(
        transport: controller.api.transport,
        id: id,
        data: {
          'nama_barang': updated.itemName,
          'kategori_barang': updated.category,
          'kondisi_barang': updated.condition,
          'catatan_tambahan': updated.description,
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _showMessage(_httpFailureMessage(response.statusCode, 'menyimpan'));
        return;
      }

      setState(() {
        itemName = updated.itemName;
        category = updated.category;
        conditionSummary = updated.condition;
        description = updated.description;
      });
      onUpdated?.call();
      _showMessage('Perubahan pengajuan berhasil disimpan.');
    } on AccountException catch (error) {
      if (mounted) _showMessage('Gagal menyimpan perubahan: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
          colors: [Color(0xFF1D2C22), Color(0xFF131D17)],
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
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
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
            color: isCompleted ? colors.secondaryContainer : Colors.transparent,
            shape: BoxShape.circle,
            border: isCompleted
                ? null
                : Border.all(
                    color: _SubmissionDetailState._outlineBorderColor,
                    width: 1.5,
                  ),
          ),
          child: isCompleted
              ? Icon(Icons.check, size: 18, color: colors.onSurface)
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

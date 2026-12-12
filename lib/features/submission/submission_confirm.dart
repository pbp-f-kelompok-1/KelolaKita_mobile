import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../account/account_controller.dart';
import '../account/account_profile.dart';
import 'services/api_client.dart';
import 'services/submission_account_service.dart';
import 'submission_success.dart';

class SubmissionConfirm extends StatefulWidget {
  const SubmissionConfirm({
    super.key,
    required this.itemName,
    required this.category,
    required this.condition,
    required this.description,
    this.imageBytes,
    this.imageName,
    this.imageUrl,
    this.accountController,
    this.apiClient,
  });

  final String itemName;
  final String category;
  final String condition;
  final String description;
  final Uint8List? imageBytes;
  final String? imageName;
  final String? imageUrl;
  final AccountController? accountController;
  final ApiClient? apiClient;

  @override
  State<SubmissionConfirm> createState() => _SubmissionConfirmState();
}

class _SubmissionConfirmState extends State<SubmissionConfirm> {
  late final ApiClient _apiClient;
  late final bool _ownsApiClient;
  bool _submitting = false;
  bool _loginRequired = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _ownsApiClient = widget.apiClient == null;
    _apiClient = widget.apiClient ?? ApiClient();
  }

  @override
  void dispose() {
    if (_ownsApiClient) _apiClient.close();
    super.dispose();
  }

  Future<void> _submit(String displayTitle) async {
    if (_submitting) return;
    final controller = widget.accountController;
    if (controller == null) {
      setState(() {
        _submitError = 'Masuk dan verifikasi sesi akun sebelum mengirim.';
        _loginRequired = true;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
      _loginRequired = false;
    });

    try {
      final sessionStatus = await SubmissionAccountService.ensureVerified(
        context: context,
        controller: controller,
      );
      if (!mounted) return;
      if (sessionStatus != SubmissionSessionStatus.verified) {
        setState(() {
          _submitting = false;
          _loginRequired =
              sessionStatus == SubmissionSessionStatus.notVerified ||
              sessionStatus == SubmissionSessionStatus.unavailable;
          _submitError = switch (sessionStatus) {
            SubmissionSessionStatus.busy =>
              'Sesi akun sedang diproses. Tunggu sebentar, lalu coba lagi.',
            SubmissionSessionStatus.unavailable => 'Sesi akun belum dapat diverifikasi. Periksa sesi sebelum mengirim.',
            SubmissionSessionStatus.notVerified =>
              'Anda belum masuk. Pengajuan belum dikirim.',
            SubmissionSessionStatus.cancelled => 'Pemeriksaan sesi dibatalkan.',
            SubmissionSessionStatus.verified => null,
          };
        });
        return;
      }

      final response = await _apiClient.postPenangananWithSession(
        transport: controller.api.transport,
        data: {
          'nama_barang': displayTitle,
          'kategori_barang': widget.category,
          'kondisi_barang': widget.condition,
          'catatan_tambahan': widget.description,
        },
        imageBytes: widget.imageBytes,
        imageName: widget.imageName,
      );
      if (!mounted) return;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute<void>(
            builder: (_) => SubmissionSuccess(itemName: displayTitle),
          ),
        );
        return;
      }

      if (response.statusCode == 401) {
        await controller.retrySession();
        if (!mounted) return;
      }

      final sessionVerified = SubmissionAccountService.isVerified(controller);
      final unavailable = controller.authStatus == AuthStatus.unavailable;
      setState(() {
        _submitting = false;
        _loginRequired = !sessionVerified || unavailable;
        _submitError = unavailable
            ? 'Sesi akun belum dapat diverifikasi. Periksa sesi sebelum mencoba kembali.'
            : !sessionVerified
            ? 'Sesi telah berakhir. Masuk kembali sebelum mengirim.'
            : _responseMessage(response);
      });
    } on AccountException catch (failure) {
      if (!mounted) return;
      final expired =
          failure.expired ||
          !controller.hasVerifiedSession ||
          controller.authStatus != AuthStatus.authenticated;
      final message = failure.code == 'api_version_mismatch'
          ? 'Endpoint pengajuan tidak tersedia. Periksa versi API dan coba lagi.'
          : failure.message;
      setState(() {
        _submitting = false;
        _loginRequired = expired;
        _submitError = expired
            ? 'Sesi telah berakhir. Masuk kembali sebelum mengirim.'
            : message;
      });
    }
  }

  String _responseMessage(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic>) {
        if (body['code'] == 'csrf_failed') {
          return 'Token keamanan tidak valid. Coba kirim kembali.';
        }
        final detail = body['detail'];
        if (detail is String && detail.trim().isNotEmpty) return detail;
        final message = body['message'];
        if (message is String && message.trim().isNotEmpty) return message;
        final errors = body['errors'];
        if (errors is Map) {
          final messages = <String>[];
          for (final entry in errors.entries) {
            final value = entry.value;
            if (value is List) {
              messages.addAll(value.whereType<String>());
            } else if (value is String) {
              messages.add(value);
            }
          }
          if (messages.isNotEmpty) return messages.join('\n');
        }
      }
    } on FormatException {
      // Fall through to an HTTP status message for non-JSON responses.
    }
    if (response.statusCode == 403) {
      return 'Permintaan ditolak. Pastikan akun memiliki izin untuk mengirim.';
    }
    return 'Pengajuan gagal (HTTP ${response.statusCode}). Coba lagi.';
  }

  Future<void> _openLogin() async {
    final controller = widget.accountController;
    if (controller == null || _submitting) return;

    final status = await SubmissionAccountService.ensureVerified(
      context: context,
      controller: controller,
    );
    if (!mounted) return;
    setState(() {
      _loginRequired = status != SubmissionSessionStatus.verified;
      if (status == SubmissionSessionStatus.verified) {
        _submitError = 'Sesi terverifikasi. Tekan "Kirim pengajuan" untuk mencoba kembali.';
      }
    });
  }

  Future<void> _retrySession() async {
    final controller = widget.accountController;
    if (controller == null || controller.busy || _submitting) return;
    final verified = await SubmissionAccountService.retrySession(
      context: context,
      controller: controller,
    );
    if (!mounted) return;
    setState(() {
      _loginRequired = !verified;
      _submitError = verified
          ? 'Sesi akun berhasil diperiksa. Coba kirim kembali.'
          : controller.error ?? 'Sesi akun belum dapat diverifikasi.';
    });
  }

  // Warna pill status "Siap dikirim" sesuai desain
  static const Color _badgeBgColor = Color(0xFF283A2C);
  static const Color _badgeTextColor = Color(0xFF8DD89A);
  static const Color _outlineBorderColor = Color(0xFF3E4E43);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final displayTitle = widget.itemName.trim().isEmpty
        ? 'Meja belajar kayu'
        : widget.itemName.trim();
    final displayCategory = widget.category.trim().isEmpty
        ? 'Perabot rumah tangga'
        : widget.category.trim();
    final displayCondition = widget.condition.trim().isEmpty
        ? 'Layak pakai'
        : widget.condition.trim();
    // Catatan tambahan opsional: bila kosong, tampilkan keterangan netral,
    // bukan contoh isi, agar ringkasan sesuai dengan data yang dikirim.
    final description = widget.description.trim();
    final hasDescription = description.isNotEmpty;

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
                            hasDescription
                                ? description
                                : 'Tidak ada catatan tambahan.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: hasDescription
                                  ? colors.onSurface.withValues(alpha: 0.9)
                                  : colors.onSurfaceVariant,
                              fontStyle: hasDescription
                                  ? FontStyle.normal
                                  : FontStyle.italic,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_submitError != null) ...[
                    Text(
                      _submitError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.error),
                    ),
                    if (_loginRequired && widget.accountController != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: widget.accountController!.busy
                            ? null
                            : widget.accountController!.authStatus ==
                                  AuthStatus.unavailable
                            ? _retrySession
                            : _openLogin,
                        child: Text(
                          widget.accountController!.authStatus ==
                                  AuthStatus.unavailable
                              ? 'Periksa sesi'
                              : 'Masuk kembali',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _submitting
                          ? null
                          : () => _submit(displayTitle),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        shape: const StadiumBorder(),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'Kirim pengajuan',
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
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoPreview(ColorScheme colors) {
    if (widget.imageBytes != null) {
      return Image.memory(widget.imageBytes!, fit: BoxFit.cover);
    }
    if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty) {
      return Image.network(
        widget.imageUrl!,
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
              'Pratinjau foto barang',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

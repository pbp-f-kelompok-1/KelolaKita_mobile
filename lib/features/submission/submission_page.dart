import 'dart:convert';

import 'package:flutter/material.dart';

import '../account/account_access_page.dart';
import '../account/account_controller.dart';
import '../account/account_page.dart';
import 'submission_detail.dart';
import 'submission_form.dart';
import 'models/pemeriksaan.dart';
import 'services/api_client.dart';
import 'services/submission_account_service.dart';

String _formatSubmissionDate(DateTime? date) {
  if (date == null) return 'Tanggal tidak tersedia';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')} '
      '${months[local.month - 1]} ${local.year}';
}

class SubmissionPage extends StatefulWidget {
  const SubmissionPage({
    super.key,
    this.apiClient,
    this.accountController,
    this.onOpenProfile,
  });

  final ApiClient? apiClient;
  final AccountController? accountController;
  final VoidCallback? onOpenProfile;

  @override
  State<SubmissionPage> createState() => _SubmissionPageState();
}

class _SubmissionPageState extends State<SubmissionPage> {
  static const Color _statusPendingColor = Color(0xFFE8C55B);
  static const Color _statusAcceptedColor = Color(0xFF6DD47E);

  late final ApiClient _apiClient;
  late final bool _ownsApiClient;
  late Future<List<Pemeriksaan>> _submissionsFuture;

  @override
  void initState() {
    super.initState();
    _ownsApiClient = widget.apiClient == null;
    _apiClient = widget.apiClient ?? ApiClient();
    _submissionsFuture = _fetchSubmissions();
  }

  @override
  void dispose() {
    if (_ownsApiClient) _apiClient.close();
    super.dispose();
  }

  Future<List<Pemeriksaan>> _fetchSubmissions() async {
    final controller = widget.accountController;
    final response = controller == null
        ? await _apiClient.getPenanganan()
        : await _apiClient.getPenangananWithSession(
            transport: controller.api.transport,
          );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server returned HTTP ${response.statusCode}.');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final results = decoded is List
        ? decoded
        : decoded is Map<String, dynamic>
        ? decoded['results']
        : null;
    if (results is! List) {
      throw const FormatException('Daftar pengajuan tidak sesuai format.');
    }

    return results
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Data pengajuan tidak sesuai format.');
          }
          return Pemeriksaan.fromJson(item);
        })
        .toList(growable: false);
  }

  void _retry() {
    final retryFuture = _fetchSubmissions();
    setState(() {
      _submissionsFuture = retryFuture;
    });
  }

  Future<void> _retrySessionAndOpenForm() async {
    final controller = widget.accountController;
    if (controller == null || controller.busy) return;

    final verified = await SubmissionAccountService.retrySession(
      context: context,
      controller: controller,
    );
    if (!mounted) return;

    if (verified) {
      await _openSubmissionForm();
      return;
    }

    _showSessionNotice(
      controller.authStatus == AuthStatus.unavailable
          ? 'Sesi akun belum dapat diverifikasi. Coba periksa kembali.'
          : 'Anda perlu masuk untuk mengajukan barang.',
    );
  }

  Future<void> _openSubmissionForm() async {
    final controller = widget.accountController;
    final sessionStatus = await SubmissionAccountService.ensureVerified(
      context: context,
      controller: controller,
    );
    if (!mounted) return;

    if (sessionStatus == SubmissionSessionStatus.busy) {
      _showSessionNotice(
        'Sedang memeriksa atau memproses sesi akun.',
        offerRetry: false,
      );
      return;
    }

    if (sessionStatus == SubmissionSessionStatus.unavailable) {
      _showSessionNotice(
        'Sesi akun belum dapat diverifikasi.',
        offerRetry: true,
      );
      return;
    }

    if (sessionStatus != SubmissionSessionStatus.verified) {
      if (sessionStatus == SubmissionSessionStatus.notVerified) {
        _showSessionNotice('Anda belum masuk. Pengajuan dibatalkan.');
      }
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SubmissionForm(accountController: controller),
      ),
    );
  }

  void _showSessionNotice(String message, {bool offerRetry = false}) {
    final controller = widget.accountController;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: offerRetry
            ? SnackBarAction(
                label: 'Periksa sesi',
                onPressed: () {
                  if (controller != null) {
                    _retrySessionAndOpenForm();
                  }
                },
              )
            : null,
      ),
    );
  }

  Future<void> _openDetail(Pemeriksaan submission) async {
    final dateText = _formatSubmissionDate(submission.createdAt);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => SubmissionDetail(
          code: submission.id ?? 'Pengajuan',
          submissionId: submission.id,
          apiClient: _apiClient,
          accountController: widget.accountController,
          onUpdated: _refresh,
          dateText: dateText,
          itemName: submission.namaBarang,
          category: submission.kategoriBarang,
          conditionSummary: submission.kondisiBarang,
          description:
              submission.catatanTambahan ?? 'Tidak ada catatan tambahan.',
          statusLabel: submission.kategoriPenanganan,
          isPending: submission.kategoriPenanganan.toLowerCase() == 'menunggu',
          submittedAtText: dateText,
          imageUrl: submission.fotoBarang.isNotEmpty
              ? submission.fotoBarang.first.gambar
              : null,
        ),
      ),
    );
    if (changed == true && mounted) await _refresh();
  }

  Future<void> _openAccount() async {
    final controller = widget.accountController;
    if (controller == null) {
      widget.onOpenProfile?.call();
      return;
    }

    if (controller.hasVerifiedSession) {
      final onOpenProfile = widget.onOpenProfile;
      if (onOpenProfile != null) {
        onOpenProfile();
      } else {
        await Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (_) => AccountPage(controller: controller),
          ),
        );
      }
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AccountAccessPage(
          controller: controller,
          mode: AccountAccess.login,
        ),
      ),
    );
    if (!mounted) return;
    if (controller.hasVerifiedSession) await _refresh();
  }

  Future<void> _refresh() {
    final refreshedFuture = _fetchSubmissions();
    setState(() {
      _submissionsFuture = refreshedFuture;
    });
    return refreshedFuture.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        // FutureBuilder renders this error state; it should not escape refresh.
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<Pemeriksaan>>(
        future: _submissionsFuture,
        builder: (context, snapshot) {
          final submissions = snapshot.data ?? const <Pemeriksaan>[];
          final pendingCount = submissions
              .where(
                (submission) =>
                    submission.kategoriPenanganan.toLowerCase() == 'menunggu',
              )
              .length;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengajuan saya',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pantau barang sampai diterima.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  InkWell(
                    onTap: _openAccount,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_outline,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Memuat daftar pengajuan',
                    ),
                  ),
                )
              else if (snapshot.hasError)
                _SubmissionMessage(
                  icon: Icons.cloud_off_outlined,
                  message: 'Daftar pengajuan belum dapat dimuat. Periksa koneksi, lalu coba lagi.',
                  action: TextButton(
                    onPressed: _retry,
                    child: const Text('Retry'),
                  ),
                )
              else if (submissions.isEmpty)
                const _SubmissionMessage(
                  icon: Icons.inbox_outlined,
                  message: 'Belum ada pengajuan.',
                )
              else ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _StatCard(
                          count: submissions.length.toString().padLeft(2, '0'),
                          label: 'Total pengajuan',
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _StatCard(
                          count: pendingCount.toString().padLeft(2, '0'),
                          label: 'Menunggu\npemeriksaan',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Pengajuan terbaru',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                for (var index = 0; index < submissions.length; index++) ...[
                  _SubmissionItemCard(
                    submission: submissions[index],
                    statusColor: _statusColor(submissions[index]),
                    onTap: () => _openDetail(submissions[index]),
                  ),
                  if (index < submissions.length - 1)
                    const SizedBox(height: 12),
                ],
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _openSubmissionForm,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSurface,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Ajukan barang lain',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _statusColor(Pemeriksaan submission) {
    final status = submission.kategoriPenanganan.toLowerCase();
    return status.contains('diterima') ||
            status.contains('disetujui') ||
            status.contains('selesai')
        ? _statusAcceptedColor
        : _statusPendingColor;
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.count, required this.label});

  final String count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              count,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmissionItemCard extends StatelessWidget {
  const _SubmissionItemCard({
    required this.submission,
    required this.statusColor,
    required this.onTap,
  });

  final Pemeriksaan submission;
  final Color statusColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: colors.onSurface,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      submission.namaBarang,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${submission.kategoriBarang} · ${_formatSubmissionDate(submission.createdAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      submission.kategoriPenanganan,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubmissionMessage extends StatelessWidget {
  const _SubmissionMessage({
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 40, color: colors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}

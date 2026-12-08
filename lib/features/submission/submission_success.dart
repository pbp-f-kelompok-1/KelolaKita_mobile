import 'package:flutter/material.dart';

class SubmissionSuccess extends StatelessWidget {
  const SubmissionSuccess({
    super.key,
    required this.itemName,
    this.submittedAtText,
  });

  final String itemName;
  final String? submittedAtText;

  // Warna kartu hijau tua "Satu barang. Kesempatan baru." sesuai desain SVG
  static const Color _heroCardColor = Color(0xFF1D3624);
  static const Color _stepCircleBorderColor = Color(0xFF3E4E43);

  String _formatCurrentTimestamp() {
    if (submittedAtText != null && submittedAtText!.trim().isNotEmpty) {
      return submittedAtText!.trim();
    }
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
    final now = DateTime.now();
    final day = now.day.toString().padLeft(2, '0');
    final month = months[now.month - 1];
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$day $month · $hour.$minute';
  }

  void _backToFirstRoute(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final displayTitle = itemName.trim().isEmpty
        ? 'Meja belajar kayu'
        : itemName.trim();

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
                        onTap: () => _backToFirstRoute(context),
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
                              'Pengajuan terkirim',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Terima kasih telah ikut berbagi.',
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

                  // Kartu Hero Hijau ("Satu barang. Kesempatan baru.")
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: _heroCardColor,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check,
                          color: colors.onSurface,
                          size: 26,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Satu barang.\nKesempatan baru.',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '$displayTitle sudah masuk antrean pemeriksaan.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Kartu Stepper Status Pengajuan
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _StatusStepRow(
                            isCompleted: true,
                            title: 'Pengajuan diterima',
                            subtitle: _formatCurrentTimestamp(),
                          ),
                          const SizedBox(height: 20),
                          const _StatusStepRow(
                            isCompleted: false,
                            title: 'Pemeriksaan petugas',
                            subtitle: 'Tunggu pembaruan status di detail',
                          ),
                          const SizedBox(height: 20),
                          const _StatusStepRow(
                            isCompleted: false,
                            title: 'Pilih jadwal setoran',
                            subtitle: 'Tersedia setelah barang diterima',
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Tombol Sekunder: Kembali ke beranda
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: () => _backToFirstRoute(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.secondaryContainer,
                        foregroundColor: colors.onSurface,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Kembali ke beranda',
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

            // === Tombol CTA Bawah ("Lihat pengajuan") ===
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: () => _backToFirstRoute(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Lihat pengajuan',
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
}

class _StatusStepRow extends StatelessWidget {
  const _StatusStepRow({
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
                    color: SubmissionSuccess._stepCircleBorderColor,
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
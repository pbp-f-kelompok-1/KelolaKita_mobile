import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../education/education_theme.dart';
import '../../education/widgets/education_widgets.dart';
import '../home_assets.dart';

class HomeHeroCard extends StatelessWidget {
  const HomeHeroCard({
    super.key,
    required this.onStartSubmission,
    required this.onViewLocations,
  });

  final VoidCallback onStartSubmission;
  final VoidCallback onViewLocations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final isUltraWide = constraints.maxWidth >= 1400;
        final isCompact = constraints.maxWidth < 400;

        final actions = Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: onStartSubmission,
              style: eduPrimaryButtonStyle(),
              icon: const Icon(LucideIcons.arrowRight, size: 18),
              label: const Text('Mulai pengajuan'),
            ),
            OutlinedButton.icon(
              onPressed: onViewLocations,
              style: eduSecondaryButtonStyle().copyWith(
                backgroundColor: WidgetStatePropertyAll(
                  EduColors.page.withValues(alpha: 0.35),
                ),
              ),
              icon: const Icon(LucideIcons.mapPin, size: 17),
              label: const Text('Lihat titik setoran'),
            ),
          ],
        );

        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const EduStatusBadge(label: 'Daur ulang, guna ulang, kurangi'),
            SizedBox(height: isWide ? 18 : 16),
            Text(
              'Kelola barang dan sampah lebih terarah',
              style:
                  (isWide
                          ? theme.textTheme.headlineMedium
                          : theme.textTheme.headlineSmall)
                      ?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        letterSpacing: -0.4,
                        color: EduColors.text,
                      ),
            ),
            const SizedBox(height: 10),
            Text(
              'Barang layak pakai bisa disalurkan. Pilah sampah untuk daur ulang, guna ulang, atau pengurangan.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: EduColors.text.withValues(alpha: 0.88),
                height: 1.48,
              ),
            ),
            const SizedBox(height: 20),
            actions,
          ],
        );

        final artwork = Image.asset(
          HomeAssets.heroArtwork,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(color: EduColors.forest),
        );

        return Card(
          color: EduColors.forest,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EduRadii.card),
            side: const BorderSide(color: EduColors.line),
          ),
          child: isWide
              ? Padding(
                  padding: EdgeInsets.all(isUltraWide ? 34 : 28),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 3, child: copy),
                      SizedBox(width: isUltraWide ? 36 : 28),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isUltraWide ? 520 : 440,
                              maxHeight: isUltraWide ? 300 : 270,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                EduRadii.inner,
                              ),
                              child: AspectRatio(
                                aspectRatio: isUltraWide ? 16 / 10 : 4 / 3,
                                child: artwork,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Stack(
                  children: [
                    Positioned.fill(child: artwork),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              EduColors.page.withValues(alpha: 0.42),
                              EduColors.page.withValues(alpha: 0.86),
                              EduColors.forest.withValues(alpha: 0.96),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(isCompact ? 18 : 22),
                      child: copy,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

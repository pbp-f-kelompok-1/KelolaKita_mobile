import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../education/education_theme.dart';
import '../../education/widgets/education_widgets.dart';
import '../home_assets.dart';
import '../home_models.dart';
import 'home_shared_widgets.dart';

class HomeImpactSection extends StatelessWidget {
  const HomeImpactSection({
    super.key,
    required this.stats,
    required this.onOpenDistributions,
    required this.onOpenPartners,
    required this.onOpenArticles,
    required this.onOpenEvents,
    this.loading = false,
    this.statsUnavailable = false,
    this.noticeMessage,
    this.noticeIcon = LucideIcons.wifiOff,
    this.onRetry,
  });

  final HomeImpactStats stats;
  final VoidCallback onOpenDistributions;
  final VoidCallback onOpenPartners;
  final VoidCallback onOpenArticles;
  final VoidCallback onOpenEvents;
  final bool loading;
  final bool statsUnavailable;
  final String? noticeMessage;
  final IconData noticeIcon;
  final VoidCallback? onRetry;

  String _formatMetric(int value) => statsUnavailable ? '—' : '$value';

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (
        value: _formatMetric(stats.distributedItems),
        unit: 'barang',
        label: 'Barang tersalurkan',
        asset: HomeAssets.distributionIcon,
        icon: LucideIcons.packageCheck,
        accent: EduColors.lime,
        onTap: onOpenDistributions,
      ),
      (
        value: _formatMetric(stats.activePartners),
        unit: 'lokasi',
        label: 'Mitra aktif',
        asset: HomeAssets.partnerIcon,
        icon: LucideIcons.usersRound,
        accent: EduColors.warning,
        onTap: onOpenPartners,
      ),
      (
        value: _formatMetric(stats.publishedArticles),
        unit: 'artikel',
        label: 'Panduan terbit',
        asset: HomeAssets.eduArticleIcon,
        icon: LucideIcons.bookOpen,
        accent: EduColors.success,
        onTap: onOpenArticles,
      ),
      (
        value: _formatMetric(stats.upcomingEvents),
        unit: 'agenda',
        label: 'Agenda mendatang',
        asset: HomeAssets.agendaIcon,
        icon: LucideIcons.calendarDays,
        accent: EduColors.lime,
        onTap: onOpenEvents,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EduSectionHeader(
          title: 'Dampak nyata',
          actionLabel: 'Catatan penyaluran',
          onAction: onOpenDistributions,
        ),
        const SizedBox(height: 10),
        if (loading)
          const EduResponsiveGrid(
            breakpoint: 330,
            tabletColumns: 2,
            desktopColumns: 4,
            children: [
              HomeMetricPlaceholder(),
              HomeMetricPlaceholder(),
              HomeMetricPlaceholder(),
              HomeMetricPlaceholder(),
            ],
          )
        else
          EduResponsiveGrid(
            breakpoint: 330,
            tabletColumns: 2,
            desktopColumns: 4,
            children: [
              for (final item in metrics)
                Semantics(
                  container: true,
                  button: true,
                  excludeSemantics: true,
                  label: '${item.label}: ${item.value} ${item.unit}',
                  child: HomeCard(
                    padding: const EdgeInsets.all(14),
                    onTap: item.onTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 50),
                      child: Row(
                        children: [
                          Edu3dIconBox(
                            assetPath: item.asset,
                            fallbackIcon: item.icon,
                            size: 46,
                            accent: item.accent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        item.value,
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: EduColors.lime,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        item.unit,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: EduColors.muted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: EduColors.muted,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (!loading && noticeMessage != null) ...[
          const SizedBox(height: 10),
          HomeInlineNotice(
            message: noticeMessage!,
            icon: noticeIcon,
            onRetry: onRetry,
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'Angka dihitung langsung dari data publik KelolaKita.',
          style: TextStyle(fontSize: 11.5, color: EduColors.control),
        ),
      ],
    );
  }
}

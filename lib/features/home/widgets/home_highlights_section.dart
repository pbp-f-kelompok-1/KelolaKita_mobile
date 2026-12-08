import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../education/education_models.dart';
import '../../education/education_theme.dart';
import '../../education/widgets/education_widgets.dart';
import '../home_models.dart';
import 'home_shared_widgets.dart';

class HomeHighlightsSection extends StatelessWidget {
  const HomeHighlightsSection({
    super.key,
    required this.snapshot,
    required this.onOpenEducation,
    required this.onOpenArticle,
    required this.onOpenEvent,
    required this.onOpenDistributions,
    this.loading = false,
    this.noticeMessage,
    this.onRetry,
  });

  final HomeSnapshot snapshot;
  final VoidCallback onOpenEducation;
  final ValueChanged<EducationArticle> onOpenArticle;
  final ValueChanged<EducationEvent> onOpenEvent;
  final VoidCallback onOpenDistributions;
  final bool loading;
  final String? noticeMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      if (snapshot.latestArticle case final article?)
        _HomeHighlightCard(
          badgeLabel: article.categoryLabel,
          badgeColor: EduColors.lime,
          coverUrl: article.coverUrl,
          fallbackAsset: kArticleFallbackAsset,
          fallbackIcon: LucideIcons.bookOpen,
          title: article.title,
          subtitle: article.summary,
          metaItems: [
            (
              icon: LucideIcons.clock,
              label: '${article.readMinutes} menit baca',
            ),
            if (article.publishedAt case final publishedAt?)
              (icon: LucideIcons.calendar, label: formatEduDate(publishedAt)),
          ],
          onTap: () => onOpenArticle(article),
        ),
      if (snapshot.nextEvent case final event?)
        _HomeHighlightCard(
          badgeLabel: formatEduDate(event.startAt),
          badgeColor: EduColors.warning,
          coverUrl: event.coverUrl,
          fallbackAsset: kAgendaFallbackAsset,
          fallbackIcon: LucideIcons.calendarDays,
          title: event.title,
          subtitle: event.description.trim().isNotEmpty
              ? event.description
              : event.locationAddress,
          metaItems: [
            if (event.locationName.trim().isNotEmpty)
              (icon: LucideIcons.mapPin, label: event.locationName),
            (
              icon: LucideIcons.clock,
              label: '${formatEduTime(event.startAt)} WIB',
            ),
          ],
          onTap: () => onOpenEvent(event),
        ),
      if (snapshot.latestDistribution case final dist?)
        _HomeHighlightCard(
          badgeLabel: dist.statusLabel,
          badgeColor: EduColors.success,
          coverUrl: dist.coverUrl,
          fallbackAsset: kDistributionFallbackAsset,
          fallbackIcon: LucideIcons.packageCheck,
          title: dist.itemName,
          subtitle: dist.description.trim().isNotEmpty
              ? dist.description
              : 'Disalurkan ke ${dist.destinationName}',
          metaItems: [
            (icon: LucideIcons.package2, label: '${dist.quantity} unit'),
            if (dist.destinationName.trim().isNotEmpty)
              (icon: LucideIcons.mapPin, label: dist.destinationName),
          ],
          onTap: onOpenDistributions,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EduSectionHeader(
          title: 'Edukasi & komunitas terbaru',
          actionLabel: 'Lihat edukasi',
          onAction: onOpenEducation,
        ),
        const SizedBox(height: 10),
        if (loading)
          const EduResponsiveGrid(
            tabletColumns: 2,
            desktopColumns: 3,
            children: [
              HomeHighlightPlaceholder(),
              HomeHighlightPlaceholder(),
              HomeHighlightPlaceholder(),
            ],
          )
        else if (cards.isEmpty)
          EduEmptyState(
            icon: LucideIcons.sparkles,
            title: 'Sorotan terbaru belum tersedia',
            subtitle:
                noticeMessage ??
                'Jelajahi pusat edukasi untuk membaca panduan 3R, agenda komunitas, dan riwayat penyaluran.',
            actionLabel: onRetry != null ? 'Muat ulang' : 'Buka edukasi',
            onAction: onRetry ?? onOpenEducation,
          )
        else ...[
          EduResponsiveGrid(
            tabletColumns: 2,
            desktopColumns: 3,
            children: cards,
          ),
          if (noticeMessage != null) ...[
            const SizedBox(height: 12),
            HomeInlineNotice(
              message: noticeMessage!,
              onRetry: onRetry,
            ),
          ],
        ],
      ],
    );
  }
}

class _HomeHighlightCard extends StatelessWidget {
  const _HomeHighlightCard({
    required this.badgeLabel,
    required this.badgeColor,
    required this.coverUrl,
    required this.fallbackAsset,
    required this.fallbackIcon,
    required this.title,
    required this.subtitle,
    required this.metaItems,
    required this.onTap,
  });

  final String badgeLabel;
  final Color badgeColor;
  final String coverUrl;
  final String fallbackAsset;
  final IconData fallbackIcon;
  final String title;
  final String subtitle;
  final List<({IconData icon, String label})> metaItems;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return HomeCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: EduNetworkImage(
              url: coverUrl,
              fallbackAsset: fallbackAsset,
              fallbackIcon: fallbackIcon,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EduStatusBadge(
                  label: badgeLabel,
                  foreground: badgeColor,
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                if (subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: EduColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
                if (metaItems.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      for (final item in metaItems)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.icon,
                              size: 14,
                              color: EduColors.muted,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: EduColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../education/education_models.dart';
import '../education/education_theme.dart';
import 'home_assets.dart';

class HomeImpactStats {
  const HomeImpactStats({
    required this.distributedItems,
    required this.activePartners,
    required this.publishedArticles,
    required this.upcomingEvents,
  });

  const HomeImpactStats.empty()
    : distributedItems = 0,
      activePartners = 0,
      publishedArticles = 0,
      upcomingEvents = 0;

  final int distributedItems;
  final int activePartners;
  final int publishedArticles;
  final int upcomingEvents;
}

class HomeSnapshot {
  const HomeSnapshot({
    required this.stats,
    this.latestArticle,
    this.nextEvent,
    this.latestDistribution,
  });

  const HomeSnapshot.empty()
    : stats = const HomeImpactStats.empty(),
      latestArticle = null,
      nextEvent = null,
      latestDistribution = null;

  final HomeImpactStats stats;
  final EducationArticle? latestArticle;
  final EducationEvent? nextEvent;
  final EducationDistribution? latestDistribution;

  bool get hasAnyHighlight =>
      latestArticle != null || nextEvent != null || latestDistribution != null;
}

class HomePathSpec {
  const HomePathSpec({
    required this.id,
    required this.title,
    required this.description,
    required this.bullets,
    required this.actionLabel,
    required this.iconAsset,
    required this.fallbackIcon,
    required this.accent,
    required this.targetTabIndex,
  });

  final String id;
  final String title;
  final String description;
  final List<String> bullets;
  final String actionLabel;
  final String iconAsset;
  final IconData fallbackIcon;
  final Color accent;
  final int targetTabIndex;
}

const List<HomePathSpec> kHome3rPaths = [
  HomePathSpec(
    id: 'recycle',
    title: 'Recycle',
    description:
        'Barang yang masih bisa didaur ulang diarahkan ke bank sampah lewat titik setoran mitra.',
    bullets: [
      'Pilih titik setoran terdekat',
      'Atur jadwal antar atau penjemputan',
      'Diproses menjadi bahan baru',
    ],
    actionLabel: 'Cari titik setoran',
    iconAsset: HomeAssets.recycleIcon,
    fallbackIcon: LucideIcons.recycle,
    accent: EduColors.lime,
    targetTabIndex: HomeTabIndex.lokasi,
  ),
  HomePathSpec(
    id: 'reuse',
    title: 'Reuse',
    description:
        'Barang yang masih layak pakai disalurkan ke panti asuhan dan komunitas yang membutuhkan.',
    bullets: [
      'Barang masih berfungsi baik',
      'Mitra penyaluran terverifikasi',
      'Riwayat penyaluran terbuka',
    ],
    actionLabel: 'Lihat catatan penyaluran',
    iconAsset: HomeAssets.reuseIcon,
    fallbackIcon: LucideIcons.heartHandshake,
    accent: EduColors.warning,
    targetTabIndex: HomeTabIndex.edukasi,
  ),
  HomePathSpec(
    id: 'reduce',
    title: 'Reduce',
    description:
        'Kurangi sampah baru lewat panduan praktis, agenda komunitas, dan pilihan produk guna ulang.',
    bullets: [
      'Panduan rumah tangga harian',
      'Agenda kegiatan komunitas',
      'Katalog produk guna ulang',
    ],
    actionLabel: 'Buka halaman edukasi',
    iconAsset: HomeAssets.reduceIcon,
    fallbackIcon: LucideIcons.leaf,
    accent: EduColors.success,
    targetTabIndex: HomeTabIndex.edukasi,
  ),
];

class HomeQuickActionSpec {
  const HomeQuickActionSpec({
    required this.label,
    required this.semanticHint,
    required this.iconAsset,
    required this.fallbackIcon,
    required this.targetTabIndex,
  });

  final String label;
  final String semanticHint;
  final String iconAsset;
  final IconData fallbackIcon;
  final int targetTabIndex;
}

const List<HomeQuickActionSpec> kHomeQuickActions = [
  HomeQuickActionSpec(
    label: 'Ajukan barang',
    semanticHint: 'Buka tab pengajuan barang',
    iconAsset: HomeAssets.submitIcon,
    fallbackIcon: LucideIcons.packagePlus,
    targetTabIndex: HomeTabIndex.ajukan,
  ),
  HomeQuickActionSpec(
    label: 'Titik setoran',
    semanticHint: 'Buka peta lokasi titik setoran',
    iconAsset: HomeAssets.locationIcon,
    fallbackIcon: LucideIcons.mapPin,
    targetTabIndex: HomeTabIndex.lokasi,
  ),
  HomeQuickActionSpec(
    label: 'Jadwal setor',
    semanticHint: 'Buka tab jadwal penyetoran',
    iconAsset: HomeAssets.scheduleIcon,
    fallbackIcon: LucideIcons.calendarClock,
    targetTabIndex: HomeTabIndex.jadwal,
  ),
  HomeQuickActionSpec(
    label: 'Edukasi 3R',
    semanticHint: 'Buka pusat edukasi dan komunitas',
    iconAsset: HomeAssets.eduArticleIcon,
    fallbackIcon: LucideIcons.bookOpen,
    targetTabIndex: HomeTabIndex.edukasi,
  ),
];

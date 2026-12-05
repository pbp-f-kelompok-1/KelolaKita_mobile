import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'article_detail_page.dart';
import 'article_list_page.dart';
import 'distribution_list_page.dart';
import 'education_api.dart';
import 'education_manage_page.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'event_detail_page.dart';
import 'event_list_page.dart';
import 'partner_list_page.dart';
import 'widgets/education_widgets.dart';
import 'widgets/staff_login_sheet.dart';

class _HubSnapshot {
  const _HubSnapshot({
    required this.articles,
    required this.events,
    required this.distributions,
    required this.partners,
  });

  final PaginatedResult<EducationArticle> articles;
  final PaginatedResult<EducationEvent> events;
  final DistributionPageResult distributions;
  final PaginatedResult<EducationPartner>? partners;
}

class EducationPage extends StatefulWidget {
  const EducationPage({super.key, this.api});

  final EducationApi? api;

  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  late final EducationApi _api;
  late final bool _ownsApi;
  late Future<_HubSnapshot> _hubFuture;
  bool _checkingStaff = false;

  @override
  void initState() {
    super.initState();
    _ownsApi = widget.api == null;
    _api = widget.api ?? EducationApi();
    _hubFuture = _loadHub();
  }

  @override
  void dispose() {
    if (_ownsApi) _api.close();
    super.dispose();
  }

  Future<_HubSnapshot> _loadHub() async {
    final core = await Future.wait<Object?>([
      _api.fetchArticles(),
      _api.fetchEvents(),
      _api.fetchDistributions(),
    ]);
    PaginatedResult<EducationPartner>? partners;
    try {
      partners = await _api.fetchPartners();
    } on EducationApiException catch (error) {
      // Server CP1 lama belum menyediakan /partners/; tetap tampilkan hub inti.
      if (error.statusCode != 404) rethrow;
    }
    return _HubSnapshot(
      articles: core[0] as PaginatedResult<EducationArticle>,
      events: core[1] as PaginatedResult<EducationEvent>,
      distributions: core[2] as DistributionPageResult,
      partners: partners,
    );
  }

  Future<void> _refresh() async {
    final next = _loadHub();
    setState(() {
      _hubFuture = next;
    });
    try {
      await next;
    } catch (_) {
      // Kesalahan ditampilkan lewat FutureBuilder.
    }
  }

  void _openArticle(EducationArticle article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailPage(article: article, api: _api),
      ),
    );
  }

  void _openArticleCatalog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleListPage(api: _api),
      ),
    );
  }

  void _openEventList() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventListPage(api: _api),
      ),
    );
  }

  void _openEventDetail(EducationEvent event) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailPage(event: event, api: _api),
      ),
    );
  }

  void _openDistributionList() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DistributionListPage(api: _api),
      ),
    );
  }

  void _openPartnerList() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartnerListPage(api: _api),
      ),
    );
  }

  Future<void> _openManageFlow() async {
    if (_checkingStaff) return;
    setState(() => _checkingStaff = true);
    var authorized = false;
    try {
      final status = await _api.checkStaffStatus();
      authorized = status.isStaff;
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() => _checkingStaff = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      return;
    } catch (_) {
      authorized = false;
    }

    if (!mounted) return;
    setState(() => _checkingStaff = false);
    if (!authorized) {
      authorized = await showStaffLoginSheet(context, _api);
    }
    if (!mounted || !authorized) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EducationManagePage(api: _api),
      ),
    );
    if (!mounted) return;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      color: EduColors.primaryButton,
      backgroundColor: EduColors.surface,
      onRefresh: _refresh,
      child: FutureBuilder<_HubSnapshot>(
        future: _hubFuture,
        builder: (context, snapshot) {
          final data = snapshot.data;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edukasi & komunitas',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: EduColors.text,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Ide sederhana, kebiasaan lebih baik.',
                          style: TextStyle(
                            fontSize: 13,
                            color: EduColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _checkingStaff ? null : _openManageFlow,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: EduColors.lime,
                      side: const BorderSide(color: EduColors.line),
                      backgroundColor: EduColors.surface,
                      minimumSize: const Size(48, 48),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
                    label: const Text(
                      'Kelola',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Bukan dibuang.\nBisa berguna lagi.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.12,
                  letterSpacing: -0.5,
                  color: EduColors.text,
                ),
              ),
              const SizedBox(height: 18),
              if (snapshot.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: EduColors.primaryButton,
                      semanticsLabel: 'Memuat edukasi',
                    ),
                  ),
                )
              else if (data == null)
                EduErrorState(
                  message: snapshot.error is EducationApiException
                      ? (snapshot.error as EducationApiException).message
                      : 'Konten belum bisa dimuat.',
                  onRetry: () => setState(() {
                    _hubFuture = _loadHub();
                  }),
                )
              else ...[
                if (data.articles.results.isNotEmpty)
                  _HeroArticleCard(
                    article: data.articles.results.first,
                    onRead: () => _openArticle(data.articles.results.first),
                  )
                else
                  const EduEmptyState(
                    icon: LucideIcons.bookOpen,
                    title: 'Belum ada panduan terbit',
                    subtitle:
                        'Artikel edukasi akan tampil di sini setelah diterbitkan pengelola.',
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: EduStatCard(
                        value: '${data.partners?.count ?? 0}',
                        label: 'Mitra penyaluran aktif',
                        onTap: _openPartnerList,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: EduStatCard(
                        value: '${data.events.count}',
                        label: 'Agenda mendatang',
                        onTap: _openEventList,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _QuickNavGrid(
                  onOpenArticles: _openArticleCatalog,
                  onOpenEvents: _openEventList,
                  onOpenDistributions: _openDistributionList,
                  onOpenPartners: _openPartnerList,
                ),
                const SizedBox(height: 24),
                EduSectionHeader(
                  title: 'Panduan terbaru',
                  actionLabel: 'Semua',
                  onAction: _openArticleCatalog,
                ),
                const SizedBox(height: 10),
                if (data.articles.results.length <= 1)
                  const EduEmptyState(
                    icon: LucideIcons.bookOpen,
                    title: 'Belum ada artikel tambahan',
                    subtitle: 'Artikel terbaru lainnya akan tampil di sini.',
                  )
                else
                  ...data.articles.results
                      .skip(1)
                      .take(4)
                      .map(
                        (article) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ArticlePreviewTile(
                            article: article,
                            onTap: () => _openArticle(article),
                          ),
                        ),
                      ),
                const SizedBox(height: 20),
                EduSectionHeader(
                  title: 'Agenda mendatang',
                  actionLabel: 'Lihat semua',
                  onAction: _openEventList,
                ),
                const SizedBox(height: 10),
                if (data.events.results.isEmpty)
                  const EduEmptyState(
                    icon: LucideIcons.calendarDays,
                    title: 'Belum ada agenda mendatang',
                    subtitle:
                        'Agenda baru akan tampil setelah dijadwalkan pengelola.',
                  )
                else
                  ...data.events.results.take(3).map(
                    (event) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _EventPreviewTile(
                        event: event,
                        onTap: () => _openEventDetail(event),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                EduSectionHeader(
                  title: 'Catatan penyaluran terbaru',
                  actionLabel: 'Semua',
                  onAction: _openDistributionList,
                ),
                const SizedBox(height: 10),
                if (data.distributions.page.results.isEmpty)
                  const EduEmptyState(
                    icon: LucideIcons.package,
                    title: 'Belum ada catatan penyaluran',
                    subtitle:
                        'Catatan akan muncul setelah barang tersalurkan.',
                  )
                else
                  ...data.distributions.page.results.take(3).map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DistributionPreviewTile(entry: entry),
                    ),
                  ),
                if (data.partners != null) ...[
                  const SizedBox(height: 20),
                  EduSectionHeader(
                    title: 'Mitra penyaluran',
                    actionLabel: 'Semua',
                    onAction: _openPartnerList,
                  ),
                  const SizedBox(height: 10),
                  if (data.partners!.results.isEmpty)
                    const EduEmptyState(
                      icon: LucideIcons.usersRound,
                      title: 'Belum ada mitra aktif',
                      subtitle:
                          'Mitra panti asuhan dan komunitas akan tampil di sini.',
                    )
                  else
                    ...data.partners!.results.take(3).map(
                      (partner) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PartnerPreviewTile(
                          partner: partner,
                          onTap: () => showPartnerDetailSheet(context, partner),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                const EduSectionHeader(
                  title: 'Produk guna ulang',
                  subtitle: 'Alternatif ramah lingkungan untuk aktivitas harian.',
                ),
                const SizedBox(height: 12),
                _ReusableProductsCarousel(api: _api),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HeroArticleCard extends StatelessWidget {
  const _HeroArticleCard({required this.article, required this.onRead});

  final EducationArticle article;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: EduColors.forest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: InkWell(
        onTap: onRead,
        child: Stack(
          children: [
            Positioned.fill(
              child: EduNetworkImage(url: article.coverUrl),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      EduColors.page.withValues(alpha: 0.32),
                      EduColors.page.withValues(alpha: 0.88),
                      EduColors.forest.withValues(alpha: 0.96),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EduStatusBadge(label: article.categoryLabel),
                  const SizedBox(height: 52),
                  Text(
                    article.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: EduColors.text,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: EduColors.text.withValues(alpha: 0.88),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: onRead,
                    style: eduPrimaryButtonStyle(),
                    icon: const Icon(LucideIcons.arrowRight, size: 18),
                    label: const Text('Baca panduan'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickNavGrid extends StatelessWidget {
  const _QuickNavGrid({
    required this.onOpenArticles,
    required this.onOpenEvents,
    required this.onOpenDistributions,
    required this.onOpenPartners,
  });

  final VoidCallback onOpenArticles;
  final VoidCallback onOpenEvents;
  final VoidCallback onOpenDistributions;
  final VoidCallback onOpenPartners;

  @override
  Widget build(BuildContext context) {
    final items = [
      (icon: LucideIcons.bookOpen, label: 'Artikel', onTap: onOpenArticles),
      (icon: LucideIcons.calendarDays, label: 'Agenda', onTap: onOpenEvents),
      (
        icon: LucideIcons.package,
        label: 'Penyaluran',
        onTap: onOpenDistributions,
      ),
      (icon: LucideIcons.usersRound, label: 'Mitra', onTap: onOpenPartners),
    ];

    return Row(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Card(
              color: EduColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(EduRadii.inner),
                side: const BorderSide(color: EduColors.line),
              ),
              child: InkWell(
                onTap: items[i].onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 84),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: EduColors.raised,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            items[i].icon,
                            color: EduColors.lime,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: EduColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ArticlePreviewTile extends StatelessWidget {
  const _ArticlePreviewTile({required this.article, required this.onTap});

  final EducationArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: EduColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(EduRadii.inner),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: EduNetworkImage(url: article.coverUrl),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.categoryLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: EduColors.lime,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: EduColors.text,
                      ),
                    ),
                    if (article.summary.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        article.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: EduColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                color: EduColors.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventPreviewTile extends StatelessWidget {
  const _EventPreviewTile({required this.event, required this.onTap});

  final EducationEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final local = event.startAt.toLocal();
    return Card(
      color: EduColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 54,
                decoration: BoxDecoration(
                  color: EduColors.raised,
                  borderRadius: BorderRadius.circular(EduRadii.inner),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${local.day}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: EduColors.lime,
                      ),
                    ),
                    Text(
                      eduMonthShort(local),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: EduColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: EduColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatEduTimeRange(event.startAt, event.endAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: EduColors.lime,
                      ),
                    ),
                    if (event.locationName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        event.locationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: EduColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                color: EduColors.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DistributionPreviewTile extends StatelessWidget {
  const _DistributionPreviewTile({required this.entry});

  final EducationDistribution entry;

  @override
  Widget build(BuildContext context) {
    final dateText = entry.distributedAt == null
        ? 'Terjadwal'
        : formatEduDate(entry.distributedAt!);
    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            EduIconBox(icon: eduDistributionIcon(entry.itemName)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.itemName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: EduColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.destinationName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: EduColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: EduColors.control,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: EduColors.raised,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: EduColors.line),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${entry.quantity}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: EduColors.lime,
                    ),
                  ),
                  const Text(
                    'brg',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: EduColors.muted,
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
}

class _PartnerPreviewTile extends StatelessWidget {
  const _PartnerPreviewTile({required this.partner, required this.onTap});

  final EducationPartner partner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = eduPartnerAccent(partner.category);
    return Card(
      color: EduColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              EduIconBox(
                icon: eduPartnerIcon(partner.category, partner.name),
                color: accent,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.categoryLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      partner.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: EduColors.text,
                      ),
                    ),
                    if (partner.cityLabel.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        partner.cityLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: EduColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                color: EduColors.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReusableProductsCarousel extends StatelessWidget {
  const _ReusableProductsCarousel({required this.api});

  final EducationApi api;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 268,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kReusableProducts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final product = kReusableProducts[index];
          return SizedBox(
            width: 224,
            child: Card(
              color: EduColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(EduRadii.card),
                side: const BorderSide(color: EduColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 118,
                    child: EduNetworkImage(
                      url: api.staticAssetUrl(product.imagePath),
                      fallbackIcon: LucideIcons.leaf,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: EduColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            product.summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: EduColors.muted,
                              height: 1.35,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            product.impactNote,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: EduColors.lime,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

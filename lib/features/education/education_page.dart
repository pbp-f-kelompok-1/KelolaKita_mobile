import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../account/account_controller.dart';
import '../account/account_header_button.dart';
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
  const EducationPage({
    super.key,
    this.onOpenProfile,
    this.api,
    this.accountController,
    this.mapTileProvider,
  });

  final VoidCallback? onOpenProfile;
  final EducationApi? api;
  final AccountController? accountController;
  final TileProvider? mapTileProvider;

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
    _api =
        widget.api ??
        EducationApi(accountTransport: widget.accountController?.api.transport);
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
        builder: (_) => EventListPage(
          api: _api,
          mapTileProvider: widget.mapTileProvider,
        ),
      ),
    );
  }

  void _openEventDetail(EducationEvent event) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailPage(
          event: event,
          api: _api,
          mapTileProvider: widget.mapTileProvider,
        ),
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
    StaffSessionStatus? status;
    try {
      final account = widget.accountController;
      if (account != null && account.authStatus == AuthStatus.restoring) {
        await account.initialize();
      }
      status = await _api.checkStaffStatus();
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() => _checkingStaff = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      return;
    } catch (_) {
      status = null;
    }

    if (!mounted) return;
    setState(() => _checkingStaff = false);
    if (status != null && status.authenticated && !status.isStaff) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akun @${status.username} bukan pengelola aktif. Keluar di tab Profil untuk masuk dengan akun pengelola.',
          ),
        ),
      );
      return;
    }

    var authorized = status?.isStaff == true;
    if (!authorized) {
      authorized = await showStaffLoginSheet(
        context,
        _api,
        accountController: widget.accountController,
      );
    }
    if (!mounted || !authorized) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EducationManagePage(
          api: _api,
          accountController: widget.accountController,
        ),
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          return FutureBuilder<_HubSnapshot>(
            future: _hubFuture,
            builder: (context, snapshot) {
              final data = snapshot.data;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: eduResponsivePadding(
                  constraints.maxWidth,
                  top: 16,
                  bottom: 28,
                ),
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
                      AccountHeaderButton(onPressed: widget.onOpenProfile),
                      const SizedBox(width: 8),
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
                        icon: const Icon(
                          LucideIcons.slidersHorizontal,
                          size: 18,
                        ),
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
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: snapshot.connectionState != ConnectionState.done
                        ? const Padding(
                            key: ValueKey('loading'),
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: EduColors.primaryButton,
                                semanticsLabel: 'Memuat edukasi',
                              ),
                            ),
                          )
                        : data == null
                        ? KeyedSubtree(
                            key: const ValueKey('error'),
                            child: EduErrorState(
                              message: snapshot.error is EducationApiException
                                  ? (snapshot.error as EducationApiException)
                                        .message
                                  : 'Konten belum bisa dimuat.',
                              onRetry: () => setState(() {
                                _hubFuture = _loadHub();
                              }),
                            ),
                          )
                        : _buildLoadedHubContent(
                            data,
                            viewportWidth: constraints.maxWidth,
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadedHubContent(
    _HubSnapshot data, {
    required double viewportWidth,
  }) {
    final isWide = viewportWidth >= 720;
    final compactQuickNav =
        viewportWidth < 380 || MediaQuery.textScalerOf(context).scale(12) > 13.5;
    final heroCard = data.articles.results.isNotEmpty
        ? _HeroArticleCard(
            article: data.articles.results.first,
            wide: isWide,
            onRead: () => _openArticle(data.articles.results.first),
          )
        : const EduEmptyState(
            icon: LucideIcons.bookOpen,
            title: 'Belum ada panduan terbit',
            subtitle:
                'Artikel edukasi akan tampil di sini setelah diterbitkan pengelola.',
          );
    final statsRow = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
    );

    return Column(
      key: const ValueKey('content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: heroCard),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    statsRow,
                    const SizedBox(height: 12),
                    _QuickNavGrid(
                      twoByTwo: true,
                      onOpenArticles: _openArticleCatalog,
                      onOpenEvents: _openEventList,
                      onOpenDistributions: _openDistributionList,
                      onOpenPartners: _openPartnerList,
                    ),
                  ],
                ),
              ),
            ],
          )
        else ...[
          heroCard,
          const SizedBox(height: 16),
          statsRow,
          const SizedBox(height: 16),
          _QuickNavGrid(
            twoByTwo: compactQuickNav,
            onOpenArticles: _openArticleCatalog,
            onOpenEvents: _openEventList,
            onOpenDistributions: _openDistributionList,
            onOpenPartners: _openPartnerList,
          ),
        ],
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
          EduResponsiveGrid(
            spacing: 10,
            tabletColumns: 2,
            ultraWideColumns: 4,
            children: [
              for (final article in data.articles.results.skip(1).take(4))
                _ArticlePreviewTile(
                  article: article,
                  onTap: () => _openArticle(article),
                ),
            ],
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
            subtitle: 'Agenda baru akan tampil setelah dijadwalkan pengelola.',
          )
        else
          EduResponsiveGrid(
            spacing: 10,
            tabletColumns: 2,
            desktopColumns: 3,
            children: [
              for (final event in data.events.results.take(3))
                _EventPreviewTile(
                  event: event,
                  onTap: () => _openEventDetail(event),
                ),
            ],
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
            subtitle: 'Catatan akan muncul setelah barang tersalurkan.',
          )
        else
          EduResponsiveGrid(
            spacing: 10,
            tabletColumns: 2,
            desktopColumns: 3,
            children: [
              for (final entry in data.distributions.page.results.take(3))
                _DistributionPreviewTile(entry: entry),
            ],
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
            EduResponsiveGrid(
              spacing: 10,
              tabletColumns: 2,
              desktopColumns: 3,
              children: [
                for (final partner in data.partners!.results.take(3))
                  _PartnerPreviewTile(
                    partner: partner,
                    onTap: () => showPartnerDetailSheet(context, partner),
                  ),
              ],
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
    );
  }
}

class _HeroArticleCard extends StatelessWidget {
  const _HeroArticleCard({
    required this.article,
    required this.onRead,
    this.wide = false,
  });

  final EducationArticle article;
  final VoidCallback onRead;
  final bool wide;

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
              child: EduNetworkImage(
                url: article.coverUrl,
                fallbackAsset: kArticleFallbackAsset,
              ),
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
                  SizedBox(height: wide ? 76 : 52),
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
    this.twoByTwo = false,
  });

  final VoidCallback onOpenArticles;
  final VoidCallback onOpenEvents;
  final VoidCallback onOpenDistributions;
  final VoidCallback onOpenPartners;
  final bool twoByTwo;

  Widget _buildNavCard(
    ({
      String iconAsset,
      IconData fallbackIcon,
      String label,
      VoidCallback onTap,
    })
    item,
  ) {
    return Expanded(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Card(
              color: EduColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(EduRadii.inner),
                side: const BorderSide(color: EduColors.line),
              ),
              child: InkWell(
                onTap: item.onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 74,
                    minWidth: double.infinity,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 40, 6, 10),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: EduColors.text,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: GestureDetector(
              onTap: item.onTap,
              behavior: HitTestBehavior.opaque,
              child: Image.asset(
                item.iconAsset,
                width: 54,
                height: 54,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  width: 38,
                  height: 38,
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    color: EduColors.raised,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    item.fallbackIcon,
                    color: EduColors.lime,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        iconAsset: kEduNavArtikelIcon,
        fallbackIcon: LucideIcons.bookOpen,
        label: 'Artikel',
        onTap: onOpenArticles,
      ),
      (
        iconAsset: kEduNavAgendaIcon,
        fallbackIcon: LucideIcons.calendarDays,
        label: 'Agenda',
        onTap: onOpenEvents,
      ),
      (
        iconAsset: kEduNavPenyaluranIcon,
        fallbackIcon: LucideIcons.package,
        label: 'Penyaluran',
        onTap: onOpenDistributions,
      ),
      (
        iconAsset: kEduNavMitraIcon,
        fallbackIcon: LucideIcons.usersRound,
        label: 'Mitra',
        onTap: onOpenPartners,
      ),
    ];

    if (twoByTwo) {
      return Column(
        children: [
          Row(
            children: [
              _buildNavCard(items[0]),
              const SizedBox(width: 8),
              _buildNavCard(items[1]),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildNavCard(items[2]),
              const SizedBox(width: 8),
              _buildNavCard(items[3]),
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          _buildNavCard(items[i]),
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
                  child: EduNetworkImage(
                    url: article.coverUrl,
                    fallbackAsset: kArticleFallbackAsset,
                  ),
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
            Edu3dIconBox(
              assetPath: eduDistributionIconAsset(entry.itemName),
              fallbackIcon: eduDistributionIcon(entry.itemName),
            ),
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
              Edu3dIconBox(
                assetPath: eduPartnerIconAsset(partner.category, partner.name),
                fallbackIcon: eduPartnerIcon(partner.category, partner.name),
                accent: accent,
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

  Widget _buildProductCard(ReusableProduct product, {required bool wide}) {
    final image = EduNetworkImage(
      url: api.staticAssetUrl(product.imagePath),
      fallbackIcon: LucideIcons.leaf,
    );
    final body = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: wide ? MainAxisSize.min : MainAxisSize.max,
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
          if (wide) const SizedBox(height: 10) else const Spacer(),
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
    );

    return Card(
      color: EduColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Column(
        mainAxisSize: wide ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            AspectRatio(aspectRatio: 16 / 10, child: image)
          else
            SizedBox(height: 118, child: image),
          if (wide) body else Expanded(child: body),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final cardHeight = 268.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 90.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < kEduTabletBreakpoint) {
          return SizedBox(
            height: cardHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kReusableProducts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: 224,
                child: _buildProductCard(kReusableProducts[index], wide: false),
              ),
            ),
          );
        }
        final columns = constraints.maxWidth >= 900 ? 4 : 2;
        return EduResponsiveGrid(
          tabletColumns: columns,
          children: [
            for (final product in kReusableProducts)
              _buildProductCard(product, wide: true),
          ],
        );
      },
    );
  }
}

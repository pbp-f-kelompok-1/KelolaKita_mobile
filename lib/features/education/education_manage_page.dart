import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../account/account_controller.dart';
import 'education_api.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'forms/article_form_page.dart';
import 'forms/distribution_form_page.dart';
import 'forms/event_form_page.dart';
import 'widgets/education_widgets.dart';

class EducationManagePage extends StatefulWidget {
  const EducationManagePage({
    super.key,
    required this.api,
    this.accountController,
  });

  final EducationApi api;
  final AccountController? accountController;

  @override
  State<EducationManagePage> createState() => _EducationManagePageState();
}

class _EducationManagePageState extends State<EducationManagePage> {
  final _articles = _TabData<EducationArticle>();
  final _events = _TabData<EducationEvent>();
  final _distributions = _TabData<EducationDistribution>();

  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    _loadTab(_articles, () => widget.api.fetchManageArticles());
    _loadTab(_events, () => widget.api.fetchManageEvents());
    _loadTab(_distributions, () => widget.api.fetchManageDistributions());
  }

  Future<void> _loadTab<T>(
    _TabData<T> state,
    Future<PaginatedResult<T>> Function() loader,
  ) async {
    setState(() {
      state.loading = true;
      state.error = null;
    });
    try {
      final res = await loader();
      if (!mounted) return;
      setState(() {
        state.items = res.results;
        state.nextUrl = res.next;
        state.loading = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        state.error = error.message;
        state.loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        state.error = 'Data pengelolaan belum bisa dimuat.';
        state.loading = false;
      });
    }
  }

  Future<void> _loadMoreTab<T>(
    _TabData<T> state,
    Future<PaginatedResult<T>> Function(String nextUrl) loader,
  ) async {
    final next = state.nextUrl;
    if (next == null || state.loadingMore) return;
    setState(() => state.loadingMore = true);
    try {
      final res = await loader(next);
      if (!mounted) return;
      setState(() {
        state.items = [...state.items, ...res.results];
        state.nextUrl = res.next;
        state.loadingMore = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() => state.loadingMore = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _confirmAndDelete<T>({
    required _TabData<T> state,
    required T item,
    required String label,
    required Future<void> Function() onDelete,
    required VoidCallback onReload,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EduColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EduRadii.card),
          side: const BorderSide(color: EduColors.line),
        ),
        title: const Text(
          'Hapus data?',
          style: TextStyle(color: EduColors.text, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Data "$label" akan dihapus permanen dari KelolaKita.',
          style: const TextStyle(color: EduColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal', style: TextStyle(color: EduColors.muted)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: EduColors.dangerSoft,
              foregroundColor: EduColors.danger,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final originalIndex = state.items.indexOf(item);
    if (originalIndex >= 0) {
      setState(() {
        state.items = List<T>.of(state.items)..removeAt(originalIndex);
      });
    }
    try {
      await onDelete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"$label" berhasil dihapus.')),
      );
      onReload();
    } on EducationApiException catch (error) {
      if (!mounted) return;
      _restoreDeletedItem(state, item, originalIndex);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      _restoreDeletedItem(state, item, originalIndex);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal menghapus data.')));
    }
  }

  void _restoreDeletedItem<T>(_TabData<T> state, T item, int index) {
    if (index < 0 || state.items.contains(item)) return;
    final next = List<T>.of(state.items);
    next.insert(index.clamp(0, next.length), item);
    setState(() => state.items = next);
  }

  Future<void> _logout() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      if (widget.accountController != null) {
        await widget.accountController!.logout();
      } else {
        await widget.api.staffLogout();
      }
    } catch (_) {
      // Tetap tutup dashboard saat logout dipicu.
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _openArticleForm([EducationArticle? article]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ArticleFormPage(api: widget.api, article: article),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            article == null
                ? 'Artikel berhasil disimpan.'
                : 'Artikel berhasil diperbarui.',
          ),
        ),
      );
      _loadTab(_articles, () => widget.api.fetchManageArticles());
    }
  }

  Future<void> _openEventForm([EducationEvent? event]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EventFormPage(api: widget.api, event: event),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            event == null
                ? 'Agenda berhasil disimpan.'
                : 'Agenda berhasil diperbarui.',
          ),
        ),
      );
      _loadTab(_events, () => widget.api.fetchManageEvents());
    }
  }

  Future<void> _openDistributionForm([EducationDistribution? entry]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DistributionFormPage(api: widget.api, entry: entry),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            entry == null
                ? 'Catatan penyaluran berhasil disimpan.'
                : 'Catatan penyaluran berhasil diperbarui.',
          ),
        ),
      );
      _loadTab(_distributions, () => widget.api.fetchManageDistributions());
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: eduAppBar(
          'Pusat Edukasi',
          actions: [
            TextButton.icon(
              onPressed: _signingOut ? null : _logout,
              icon: const Icon(LucideIcons.logOut, size: 18),
              label: const Text('Keluar'),
              style: TextButton.styleFrom(
                foregroundColor: EduColors.danger,
                minimumSize: const Size(48, 48),
              ),
            ),
          ],
          bottom: const TabBar(
            labelColor: EduColors.lime,
            unselectedLabelColor: EduColors.muted,
            indicatorColor: EduColors.primaryButton,
            dividerColor: EduColors.line,
            tabs: [
              Tab(text: 'Artikel'),
              Tab(text: 'Agenda'),
              Tab(text: 'Penyaluran'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ManageTabView<EducationArticle>(
              state: _articles,
              addLabel: 'Tulis artikel',
              emptyIcon: LucideIcons.bookOpen,
              emptyTitle: 'Belum ada artikel',
              emptySubtitle: 'Tambahkan panduan edukasi pertama.',
              onAdd: () => _openArticleForm(),
              onRefresh: () =>
                  _loadTab(_articles, () => widget.api.fetchManageArticles()),
              onLoadMore: () => _loadMoreTab(
                _articles,
                (url) => widget.api.fetchManageArticles(nextUrl: url),
              ),
              itemBuilder: (article) {
                final badge = _articleStatusBadge(article);
                final preview = article.summary.trim().isNotEmpty
                    ? article.summary.trim()
                    : article.body.trim();
                return _ManageItemCard(
                  title: article.title,
                  metaPrimary: article.categoryLabel,
                  metaSecondary: article.publishedAt == null
                      ? 'Belum dijadwalkan'
                      : formatEduDate(article.publishedAt!),
                  previewText: preview.isNotEmpty
                      ? preview
                      : 'Belum ada ringkasan artikel.',
                  imageUrl: article.coverUrl,
                  fallbackAsset: kArticleFallbackAsset,
                  badgeLabel: badge.label,
                  badgeColor: badge.color,
                  onEdit: () => _openArticleForm(article),
                  onDelete: article.id == null
                      ? null
                      : () => _confirmAndDelete<EducationArticle>(
                          state: _articles,
                          item: article,
                          label: article.title,
                          onDelete: () => widget.api.deleteArticle(article.id!),
                          onReload: () => _loadTab(
                            _articles,
                            () => widget.api.fetchManageArticles(),
                          ),
                        ),
                );
              },
            ),
            _ManageTabView<EducationEvent>(
              state: _events,
              addLabel: 'Tambah agenda',
              emptyIcon: LucideIcons.calendarDays,
              emptyTitle: 'Belum ada agenda',
              emptySubtitle: 'Tambahkan agenda komunitas mendatang.',
              onAdd: () => _openEventForm(),
              onRefresh: () =>
                  _loadTab(_events, () => widget.api.fetchManageEvents()),
              onLoadMore: () => _loadMoreTab(
                _events,
                (url) => widget.api.fetchManageEvents(nextUrl: url),
              ),
              itemBuilder: (event) {
                final badge = _eventStatusBadge(event);
                final preview = event.description.trim();
                return _ManageItemCard(
                  title: event.title,
                  metaPrimary: formatEduDateTime(event.startAt),
                  metaSecondary: event.locationName,
                  previewText: preview.isNotEmpty
                      ? preview
                      : 'Belum ada deskripsi agenda.',
                  imageUrl: event.coverUrl,
                  fallbackAsset: kAgendaFallbackAsset,
                  badgeLabel: badge.label,
                  badgeColor: badge.color,
                  onEdit: () => _openEventForm(event),
                  onDelete: () => _confirmAndDelete<EducationEvent>(
                    state: _events,
                    item: event,
                    label: event.title,
                    onDelete: () => widget.api.deleteEvent(event.id),
                    onReload: () =>
                        _loadTab(_events, () => widget.api.fetchManageEvents()),
                  ),
                );
              },
            ),
            _ManageTabView<EducationDistribution>(
              state: _distributions,
              addLabel: 'Tambah catatan',
              emptyIcon: LucideIcons.package,
              emptyTitle: 'Belum ada catatan penyaluran',
              emptySubtitle:
                  'Catat barang yang disalurkan ke panti atau komunitas.',
              onAdd: () => _openDistributionForm(),
              onRefresh: () => _loadTab(
                _distributions,
                () => widget.api.fetchManageDistributions(),
              ),
              onLoadMore: () => _loadMoreTab(
                _distributions,
                (url) => widget.api.fetchManageDistributions(nextUrl: url),
              ),
              itemBuilder: (entry) {
                final badge = _distributionStatusBadge(entry);
                final datePart = entry.distributedAt == null
                    ? 'Tanggal belum ditentukan'
                    : formatEduDate(entry.distributedAt!);
                final preview = entry.description.trim();
                return _ManageItemCard(
                  title: entry.itemName,
                  metaPrimary:
                      '${entry.quantity} barang ke ${entry.destinationName}',
                  metaSecondary: datePart,
                  previewText: preview.isNotEmpty
                      ? preview
                      : 'Belum ada keterangan penyaluran.',
                  imageUrl: entry.coverUrl,
                  fallbackAsset: kDistributionFallbackAsset,
                  badgeLabel: badge.label,
                  badgeColor: badge.color,
                  onEdit: () => _openDistributionForm(entry),
                  onDelete: () => _confirmAndDelete<EducationDistribution>(
                    state: _distributions,
                    item: entry,
                    label: entry.itemName,
                    onDelete: () => widget.api.deleteDistribution(entry.id),
                    onReload: () => _loadTab(
                      _distributions,
                      () => widget.api.fetchManageDistributions(),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

({String label, Color color}) _articleStatusBadge(EducationArticle article) {
  if (!article.isPublished) return (label: 'Draf', color: EduColors.muted);
  if (article.publishedAt != null &&
      article.publishedAt!.isAfter(DateTime.now())) {
    return (label: 'Terjadwal', color: EduColors.warning);
  }
  return (label: 'Terbit', color: EduColors.success);
}

({String label, Color color}) _eventStatusBadge(EducationEvent event) {
  if (!event.isPublished) return (label: 'Draf', color: EduColors.muted);
  if (event.startAt.isBefore(DateTime.now())) {
    return (label: 'Selesai', color: EduColors.muted);
  }
  return (label: 'Terbit', color: EduColors.success);
}

({String label, Color color}) _distributionStatusBadge(
  EducationDistribution entry,
) {
  switch (entry.status) {
    case 'delivered':
      return (label: entry.statusLabel, color: EduColors.success);
    case 'planned':
      return (label: entry.statusLabel, color: EduColors.warning);
    default:
      return (label: entry.statusLabel, color: EduColors.danger);
  }
}

class _TabData<T> {
  bool loading = true;
  bool loadingMore = false;
  String? error;
  String? nextUrl;
  List<T> items = const [];
}

class _ManageTabView<T> extends StatelessWidget {
  const _ManageTabView({
    required this.state,
    required this.addLabel,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.onAdd,
    required this.onRefresh,
    required this.onLoadMore,
    required this.itemBuilder,
  });

  final _TabData<T> state;
  final String addLabel;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final VoidCallback onAdd;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLoadMore;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: EduColors.primaryButton,
      backgroundColor: EduColors.surface,
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = isEduTabletWidth(constraints.maxWidth);
          final pad = eduResponsivePadding(
            constraints.maxWidth,
            top: 16,
            bottom: 28,
          );
          final addButton = FilledButton.icon(
            onPressed: onAdd,
            style: isWide
                ? eduPrimaryButtonStyle().copyWith(
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 20),
                    ),
                  )
                : eduPrimaryButtonStyle(),
            icon: const Icon(LucideIcons.plus, size: 20),
            label: Text(addLabel),
          );
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad.left, pad.top, pad.right, 16),
                sliver: SliverToBoxAdapter(
                  child: isWide
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              state.loading
                                  ? 'Memuat data...'
                                  : '${state.items.length} item ditampilkan',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: EduColors.muted,
                              ),
                            ),
                            addButton,
                          ],
                        )
                      : addButton,
                ),
              ),
              if (state.loading)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    pad.left,
                    0,
                    pad.right,
                    pad.bottom,
                  ),
                  sliver: const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: EduColors.primaryButton,
                        ),
                      ),
                    ),
                  ),
                )
              else if (state.error != null)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    pad.left,
                    0,
                    pad.right,
                    pad.bottom,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: EduErrorState(
                      message: state.error!,
                      onRetry: onRefresh,
                    ),
                  ),
                )
              else if (state.items.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    pad.left,
                    0,
                    pad.right,
                    pad.bottom,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: EduEmptyState(
                      icon: emptyIcon,
                      title: emptyTitle,
                      subtitle: emptySubtitle,
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    pad.left,
                    0,
                    pad.right,
                    state.nextUrl == null ? pad.bottom : 16,
                  ),
                  sliver: buildEduResponsiveSliver<T>(
                    items: state.items,
                    maxWidth: constraints.maxWidth - pad.horizontal,
                    tabletColumns: 2,
                    desktopColumns: 3,
                    ultraWideColumns: 4,
                    itemBuilder: itemBuilder,
                  ),
                ),
                if (state.nextUrl != null)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      pad.left,
                      0,
                      pad.right,
                      pad.bottom,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: buildEduLoadMoreButton(
                        loadingMore: state.loadingMore,
                        onPressed: onLoadMore,
                        wide: isWide,
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ManageItemCard extends StatelessWidget {
  const _ManageItemCard({
    required this.title,
    required this.metaPrimary,
    required this.metaSecondary,
    required this.previewText,
    required this.imageUrl,
    required this.fallbackAsset,
    required this.badgeLabel,
    required this.badgeColor,
    required this.onEdit,
    this.onDelete,
  });

  final String title;
  final String metaPrimary;
  final String metaSecondary;
  final String previewText;
  final String imageUrl;
  final String fallbackAsset;
  final String badgeLabel;
  final Color badgeColor;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final thumbSize = MediaQuery.sizeOf(context).width < 360 ? 64.0 : 76.0;
    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: thumbSize,
                    height: thumbSize,
                    child: EduNetworkImage(
                      url: imageUrl,
                      fallbackAsset: fallbackAsset,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: EduColors.text,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          EduStatusBadge(
                            label: badgeLabel,
                            foreground: badgeColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        metaPrimary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: EduColors.lime,
                        ),
                      ),
                      if (metaSecondary.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          metaSecondary,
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
              ],
            ),
            const SizedBox(height: 10),
            Text(
              previewText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: EduColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Divider(
              height: 1,
              color: EduColors.line.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 4,
                alignment: WrapAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(LucideIcons.pencil, size: 16),
                    label: const Text('Ubah'),
                    style: TextButton.styleFrom(
                      foregroundColor: EduColors.lime,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      minimumSize: const Size(48, 44),
                    ),
                  ),
                  if (onDelete != null)
                    TextButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(LucideIcons.trash2, size: 16),
                      label: const Text('Hapus'),
                      style: TextButton.styleFrom(
                        foregroundColor: EduColors.danger,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: const Size(48, 44),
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

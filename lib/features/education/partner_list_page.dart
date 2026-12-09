import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'education_api.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'widgets/education_widgets.dart';

void showPartnerDetailSheet(BuildContext context, EducationPartner partner) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: EduColors.surface,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxWidth: 560,
      maxHeight: MediaQuery.sizeOf(context).height * 0.88,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(EduRadii.card)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: EduColors.line,
                    borderRadius: BorderRadius.circular(EduRadii.pill),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              EduStatusBadge(label: partner.categoryLabel),
              const SizedBox(height: 10),
              Text(
                partner.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: EduColors.text,
                ),
              ),
              if (partner.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  partner.description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: EduColors.muted,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (partner.address.isNotEmpty)
                _PartnerFactRow(
                  icon: LucideIcons.mapPin,
                  label: 'Alamat',
                  value: partner.address,
                ),
              if (partner.cityLabel.isNotEmpty)
                _PartnerFactRow(
                  icon: LucideIcons.map,
                  label: 'Kota / Provinsi',
                  value: partner.cityLabel,
                ),
              if (partner.openHours.isNotEmpty)
                _PartnerFactRow(
                  icon: LucideIcons.clock,
                  label: 'Jam buka',
                  value: partner.openHours,
                ),
              if (partner.contactPerson.isNotEmpty)
                _PartnerFactRow(
                  icon: LucideIcons.phone,
                  label: 'Kontak',
                  value: partner.contactPerson,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PartnerFactRow extends StatelessWidget {
  const _PartnerFactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: EduColors.lime),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: EduColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: EduColors.text,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PartnerListPage extends StatefulWidget {
  const PartnerListPage({super.key, required this.api});

  final EducationApi api;

  @override
  State<PartnerListPage> createState() => _PartnerListPageState();
}

class _PartnerListPageState extends State<PartnerListPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _selectedCategory = '';
  bool _loading = true;
  bool _loadingMore = false;
  String? _errorMessage;
  String? _nextUrl;
  List<EducationPartner> _partners = const [];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.api.fetchPartners(
        query: _searchController.text,
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _partners = result.results;
        _nextUrl = result.next;
        _loading = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Daftar mitra belum bisa dimuat.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final next = _nextUrl;
    if (next == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await widget.api.fetchPartners(nextUrl: next);
      if (!mounted) return;
      setState(() {
        _partners = [..._partners, ...result.results];
        _nextUrl = result.next;
        _loadingMore = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _loadInitial);
  }

  void _resetFilters() {
    _debounce?.cancel();
    _searchController.clear();
    _selectedCategory = '';
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final hasFilter =
        _searchController.text.trim().isNotEmpty ||
        _selectedCategory.isNotEmpty;

    return Scaffold(
      appBar: eduAppBar('Mitra Penyaluran'),
      body: RefreshIndicator(
        color: EduColors.primaryButton,
        backgroundColor: EduColors.surface,
        onRefresh: _loadInitial,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = isEduTabletWidth(constraints.maxWidth);
            final isDesktop = isEduDesktopWidth(constraints.maxWidth);
            final searchField = TextField(
              controller: _searchController,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: EduColors.text),
              onChanged: _onSearchChanged,
              onSubmitted: (_) {
                _debounce?.cancel();
                _loadInitial();
              },
              decoration:
                  eduInputDecoration(
                    'Cari mitra',
                    hint: 'Cari nama panti asuhan atau komunitas...',
                  ).copyWith(
                    counterText: '',
                    prefixIcon: const Icon(
                      LucideIcons.search,
                      color: EduColors.muted,
                      size: 18,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(
                              LucideIcons.x,
                              color: EduColors.muted,
                              size: 18,
                            ),
                            onPressed: () {
                              _debounce?.cancel();
                              _searchController.clear();
                              _loadInitial();
                            },
                          )
                        : null,
                  ),
            );
            final chipsBar = Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PartnerFilterChip(
                  label: 'Semua',
                  selected: _selectedCategory.isEmpty,
                  onSelected: () {
                    setState(() => _selectedCategory = '');
                    _loadInitial();
                  },
                ),
                _PartnerFilterChip(
                  label: 'Panti Asuhan',
                  selected: _selectedCategory == 'panti_asuhan',
                  onSelected: () {
                    setState(() => _selectedCategory = 'panti_asuhan');
                    _loadInitial();
                  },
                ),
                _PartnerFilterChip(
                  label: 'Komunitas',
                  selected: _selectedCategory == 'komunitas',
                  onSelected: () {
                    setState(() => _selectedCategory = 'komunitas');
                    _loadInitial();
                  },
                ),
              ],
            );
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: eduResponsivePadding(
                constraints.maxWidth,
                top: 12,
                bottom: 28,
              ),
              children: [
                if (isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: searchField,
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: chipsBar),
                    ],
                  )
                else ...[
                  searchField,
                  const SizedBox(height: 12),
                  chipsBar,
                ],
                const SizedBox(height: 18),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _loading
                      ? const Padding(
                          key: ValueKey('loading'),
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: EduColors.primaryButton,
                              semanticsLabel: 'Memuat daftar mitra',
                            ),
                          ),
                        )
                      : _errorMessage != null
                      ? KeyedSubtree(
                          key: const ValueKey('error'),
                          child: EduErrorState(
                            message: _errorMessage!,
                            onRetry: _loadInitial,
                          ),
                        )
                      : _partners.isEmpty
                      ? KeyedSubtree(
                          key: const ValueKey('empty'),
                          child: EduEmptyState(
                            icon: LucideIcons.usersRound,
                            title: 'Mitra tidak ditemukan',
                            subtitle: hasFilter
                                ? 'Coba kata kunci atau kategori mitra lain.'
                                : 'Belum ada mitra penyaluran aktif.',
                            actionLabel: hasFilter ? 'Reset filter' : null,
                            onAction: hasFilter ? _resetFilters : null,
                          ),
                        )
                      : Column(
                          key: const ValueKey('content'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            EduResponsiveGrid(
                              tabletColumns: 2,
                              desktopColumns: 3,
                              children: [
                                for (final partner in _partners)
                                  _PartnerDirectoryCard(
                                    partner: partner,
                                    onTap: () => showPartnerDetailSheet(
                                      context,
                                      partner,
                                    ),
                                  ),
                              ],
                            ),
                            if (_nextUrl != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: buildEduLoadMoreButton(
                                  loadingMore: _loadingMore,
                                  onPressed: _loadMore,
                                  wide: isTablet,
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PartnerFilterChip extends StatelessWidget {
  const _PartnerFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      selectedColor: EduColors.primaryButton,
      backgroundColor: EduColors.surface,
      side: BorderSide(
        color: selected ? EduColors.primaryButton : EduColors.line,
      ),
      labelStyle: TextStyle(
        color: selected ? EduColors.onAccent : EduColors.text,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      shape: const StadiumBorder(),
    );
  }
}

class _PartnerDirectoryCard extends StatelessWidget {
  const _PartnerDirectoryCard({required this.partner, required this.onTap});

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
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(height: 4),
                    Text(
                      partner.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: EduColors.text,
                      ),
                    ),
                    if (partner.address.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        partner.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: EduColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (partner.cityLabel.isNotEmpty ||
                        partner.openHours.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (partner.cityLabel.isNotEmpty)
                            Text(
                              partner.cityLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                color: EduColors.muted,
                              ),
                            ),
                          if (partner.openHours.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  LucideIcons.clock,
                                  size: 12,
                                  color: EduColors.muted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    partner.openHours,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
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

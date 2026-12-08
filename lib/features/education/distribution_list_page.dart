import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'education_api.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'widgets/education_widgets.dart';

class DistributionListPage extends StatefulWidget {
  const DistributionListPage({super.key, required this.api});

  final EducationApi api;

  @override
  State<DistributionListPage> createState() => _DistributionListPageState();
}

class _DistributionListPageState extends State<DistributionListPage> {
  bool _loading = true;
  bool _loadingMore = false;
  String? _errorMessage;
  String? _nextUrl;
  DistributionStats? _stats;
  List<EducationDistribution> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.api.fetchDistributions();
      if (!mounted) return;
      setState(() {
        _items = result.page.results;
        _nextUrl = result.page.next;
        _stats = result.stats;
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
        _errorMessage = 'Catatan penyaluran belum bisa dimuat.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final next = _nextUrl;
    if (next == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await widget.api.fetchDistributions(nextUrl: next);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...result.page.results];
        _nextUrl = result.page.next;
        _stats = result.stats;
        _loadingMore = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return Scaffold(
      appBar: eduAppBar('Penyaluran'),
      body: RefreshIndicator(
        color: EduColors.primaryButton,
        backgroundColor: EduColors.surface,
        onRefresh: _loadInitial,
        child: LayoutBuilder(
          builder: (context, constraints) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: eduResponsivePadding(
              constraints.maxWidth,
              top: 12,
              bottom: 28,
            ),
            children: [
              const Text(
                'Catatan barang yang telah disalurkan ke panti asuhan dan komunitas.',
                style: TextStyle(fontSize: 13, color: EduColors.muted),
              ),
              const SizedBox(height: 16),
              if (stats != null) ...[
                Builder(
                  builder: (context) {
                    final compact = constraints.maxWidth < 460;
                    final c1 = EduStatCard(
                      value: '${stats.totalRecords}',
                      label: 'Jumlah catatan',
                      compact: compact,
                    );
                    final c2 = EduStatCard(
                      value: '${stats.totalQuantity}',
                      label: 'Total kuantitas',
                      compact: compact,
                    );
                    final c3 = EduStatCard(
                      value: '${stats.totalDestinations}',
                      label: 'Tujuan berbeda',
                      compact: compact,
                    );
                    if (constraints.maxWidth < 380) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: c1),
                                const SizedBox(width: 10),
                                Expanded(child: c2),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          c3,
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: c1),
                          const SizedBox(width: 10),
                          Expanded(child: c2),
                          const SizedBox(width: 10),
                          Expanded(child: c3),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
              ],
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _loading
                    ? const Padding(
                        key: ValueKey('loading'),
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: EduColors.primaryButton,
                            semanticsLabel: 'Memuat catatan penyaluran',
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
                    : _items.isEmpty
                    ? const EduEmptyState(
                        key: ValueKey('empty'),
                        icon: LucideIcons.package,
                        title: 'Belum ada catatan penyaluran',
                        subtitle:
                            'Catatan akan muncul setelah barang tersalurkan.',
                      )
                    : Column(
                        key: const ValueKey('content'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EduResponsiveGrid(
                            children: [
                              for (final entry in _items)
                                _DistributionLedgerCard(entry: entry),
                            ],
                          ),
                          if (_nextUrl != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: OutlinedButton(
                                onPressed: _loadingMore ? null : _loadMore,
                                style: eduSecondaryButtonStyle(),
                                child: _loadingMore
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: EduColors.primaryButton,
                                        ),
                                      )
                                    : const Text('Muat lebih banyak'),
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

class _DistributionLedgerCard extends StatelessWidget {
  const _DistributionLedgerCard({required this.entry});

  final EducationDistribution entry;

  @override
  Widget build(BuildContext context) {
    final dateText = entry.distributedAt == null
        ? '—'
        : formatEduDate(entry.distributedAt!);
    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Edu3dIconBox(
                  assetPath: eduDistributionIconAsset(entry.itemName),
                  fallbackIcon: eduDistributionIcon(entry.itemName),
                  size: 46,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.itemName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: EduColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                EduStatusBadge(
                  label: entry.statusLabel,
                  foreground: EduColors.success,
                ),
              ],
            ),
            if (entry.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                entry.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: EduColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  'Jumlah: ${entry.quantity} barang',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: EduColors.lime,
                  ),
                ),
                Text(
                  entry.destinationCategory.isNotEmpty
                      ? '${entry.destinationName} (${entry.destinationCategory})'
                      : entry.destinationName,
                  style: const TextStyle(fontSize: 12, color: EduColors.muted),
                ),
                Text(
                  dateText,
                  style: const TextStyle(fontSize: 12, color: EduColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

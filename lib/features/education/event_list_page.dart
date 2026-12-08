import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'education_api.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'event_detail_page.dart';
import 'widgets/education_widgets.dart';

class EventListPage extends StatefulWidget {
  const EventListPage({
    super.key,
    required this.api,
    this.mapTileProvider,
  });

  final EducationApi api;
  final TileProvider? mapTileProvider;

  @override
  State<EventListPage> createState() => _EventListPageState();
}

class _EventListPageState extends State<EventListPage> {
  bool _loading = true;
  bool _loadingMore = false;
  String? _errorMessage;
  String? _nextUrl;
  List<EducationEvent> _events = const [];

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
      final result = await widget.api.fetchEvents();
      if (!mounted) return;
      setState(() {
        _events = result.results;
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
        _errorMessage = 'Agenda belum bisa dimuat.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final next = _nextUrl;
    if (next == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await widget.api.fetchEvents(nextUrl: next);
      if (!mounted) return;
      setState(() {
        _events = [..._events, ...result.results];
        _nextUrl = result.next;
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

  void _openDetail(EducationEvent event) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailPage(
          event: event,
          api: widget.api,
          mapTileProvider: widget.mapTileProvider,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: eduAppBar('Agenda Komunitas'),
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
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _loading
                    ? const Padding(
                        key: ValueKey('loading'),
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: EduColors.primaryButton,
                            semanticsLabel: 'Memuat daftar agenda',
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
                    : _events.isEmpty
                    ? const EduEmptyState(
                        key: ValueKey('empty'),
                        icon: LucideIcons.calendarDays,
                        title: 'Belum ada agenda mendatang',
                        subtitle:
                            'Agenda baru akan tampil di sini setelah dijadwalkan pengelola.',
                      )
                    : Column(
                        key: const ValueKey('content'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EduResponsiveGrid(
                            children: [
                              for (final event in _events)
                                _EventListCard(
                                  event: event,
                                  onTap: () => _openDetail(event),
                                ),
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

class _EventListCard extends StatelessWidget {
  const _EventListCard({required this.event, required this.onTap});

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
                width: 54,
                height: 58,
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
                        fontSize: 18,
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
                      style: const TextStyle(
                        fontSize: 12,
                        color: EduColors.lime,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        event.locationName,
                        if (event.locationCity.isNotEmpty) event.locationCity,
                      ].join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: EduColors.muted,
                      ),
                    ),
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

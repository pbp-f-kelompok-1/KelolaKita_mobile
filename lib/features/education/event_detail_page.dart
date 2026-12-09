import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'education_api.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'widgets/education_widgets.dart';

class EventDetailPage extends StatefulWidget {
  const EventDetailPage({
    super.key,
    required this.event,
    required this.api,
    this.mapTileProvider,
  });

  final EducationEvent event;
  final EducationApi api;
  final TileProvider? mapTileProvider;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late Future<EducationEvent> _detailFuture = widget.api.fetchEventDetail(
    widget.event.id,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: eduAppBar('Agenda'),
      body: FutureBuilder<EducationEvent>(
        future: _detailFuture,
        builder: (context, snapshot) {
          final current = snapshot.data ?? widget.event;
          final error = snapshot.error;
          final isUnsupported404 =
              error is EducationApiException && error.statusCode == 404;

          return LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = isEduDesktopWidth(constraints.maxWidth);
              final infoCard = Card(
                color: EduColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(EduRadii.card),
                  side: const BorderSide(color: EduColors.line),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const EduIconBox(icon: LucideIcons.calendarDays),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Waktu pelaksanaan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: EduColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatEduDate(current.startAt),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: EduColors.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatEduTimeRange(
                                    current.startAt,
                                    current.endAt,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: EduColors.lime,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: EduColors.line, height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const EduIconBox(icon: LucideIcons.mapPin),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  current.locationCategory.isEmpty
                                      ? 'Lokasi kegiatan'
                                      : current.locationCategory,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: EduColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  current.locationName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: EduColors.text,
                                  ),
                                ),
                                if (current.locationAddress.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    current.locationAddress,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: EduColors.muted,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                                if (current.locationCity.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    current.locationCity,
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
                    ],
                  ),
                ),
              );
              final mapCard = Card(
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.map,
                                color: EduColors.lime,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Pratinjau Lokasi',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: EduColors.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (current.hasLocationCoordinates)
                            EduStatusBadge(
                              label:
                                  '${current.locationLatitude!.toStringAsFixed(4)}, ${current.locationLongitude!.toStringAsFixed(4)}',
                              foreground: EduColors.muted,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      EduLocationMapPreview(
                        latitude: current.locationLatitude,
                        longitude: current.locationLongitude,
                        height: isDesktop
                            ? 260
                            : isEduTabletWidth(constraints.maxWidth)
                            ? 220
                            : 180,
                        tileProvider: widget.mapTileProvider,
                      ),
                    ],
                  ),
                ),
              );
              return ListView(
                padding: eduResponsivePadding(
                  constraints.maxWidth,
                  top: 12,
                  bottom: 32,
                  maxWidth: isDesktop ? 1160 : kEduMaxReadingWidth,
                ),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: EduStatusBadge(label: 'Agenda komunitas'),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    current.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      color: EduColors.text,
                    ),
                  ),
                  if (current.description.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      current.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: EduColors.muted,
                        height: 1.55,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: infoCard),
                        const SizedBox(width: 16),
                        Expanded(flex: 6, child: mapCard),
                      ],
                    )
                  else ...[
                    infoCard,
                    const SizedBox(height: 16),
                    mapCard,
                  ],
                  if (snapshot.connectionState != ConnectionState.done)
                    const Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: EduColors.primaryButton,
                        ),
                      ),
                    )
                  else if (snapshot.hasError && !isUnsupported404) ...[
                    const SizedBox(height: 16),
                    EduErrorState(
                      message: error is EducationApiException
                          ? error.message
                          : 'Detail agenda belum bisa dimuat.',
                      onRetry: () => setState(() {
                        _detailFuture = widget.api.fetchEventDetail(
                          widget.event.id,
                        );
                      }),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

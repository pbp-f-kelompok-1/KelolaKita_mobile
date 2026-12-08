import 'package:flutter/material.dart';

import '../education/education_theme.dart';
import 'schedule_api.dart';
import 'schedule_form_page.dart';
import 'schedule_models.dart';
import 'widgets/schedule_widgets.dart';

/// Layar `Flutter/Jadwal/Detail`. Mengembalikan `true` lewat `Navigator.pop`
/// bila jadwal diubah atau dibatalkan, agar daftar dimuat ulang.
class ScheduleDetailPage extends StatefulWidget {
  const ScheduleDetailPage({
    super.key,
    required this.repository,
    required this.initial,
  });

  final ScheduleRepository repository;
  final Schedule initial;

  @override
  State<ScheduleDetailPage> createState() => _ScheduleDetailPageState();
}

class _ScheduleDetailPageState extends State<ScheduleDetailPage> {
  late Schedule _schedule = widget.initial;
  bool _changed = false;
  bool _cancelling = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final fresh = await widget.repository.detail(_schedule.id);
      if (mounted) setState(() => _schedule = fresh);
    } on ScheduleException catch (error) {
      if (!mounted) return;
      if (error.requiresLogin) return closeScheduleFlowForLogin(context);
      if (error.statusCode == 404) {
        setState(() {
          _gone = true;
          _changed = true;
        });
      } else {
        showScheduleSnack(context, error.message);
      }
    }
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<Schedule>(
      MaterialPageRoute(
        builder: (_) =>
            ScheduleFormPage(repository: widget.repository, editing: _schedule),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _schedule = updated;
      _changed = true;
    });
    showScheduleSnack(context, 'Jadwal penyetoran berhasil diperbarui.');
  }

  Future<void> _cancel() async {
    final confirmed = await showScheduleConfirmDialog(
      context,
      title: 'Batalkan jadwal?',
      body: 'Slot akan dilepas. Anda dapat memilih jadwal lain nanti.',
      confirmLabel: 'Batalkan jadwal',
    );
    if (!confirmed || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await widget.repository.cancel(_schedule.id);
      if (!mounted) return;
      showScheduleSnack(context, 'Jadwal berhasil dibatalkan.');
      Navigator.of(context).pop(true);
    } on ScheduleException catch (error) {
      if (!mounted) return;
      if (error.requiresLogin) return closeScheduleFlowForLogin(context);
      showScheduleSnack(
        context,
        error.uncertain
            ? 'Koneksi terputus. Periksa riwayat jadwal sebelum mencoba lagi.'
            : error.message,
      );
      _changed = true;
      await _refresh();
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  void _close() => Navigator.of(context).pop(_changed);

  @override
  Widget build(BuildContext context) {
    final schedule = _schedule;
    final (statusLabel, badgeLabel, badgeTone) = switch (schedule.status) {
      ScheduleStatus.scheduled => (
        'Dikonfirmasi',
        'Jadwal dikonfirmasi',
        BadgeTone.success,
      ),
      ScheduleStatus.locked => (
        'Terkunci',
        'Segera berlangsung',
        BadgeTone.pending,
      ),
      ScheduleStatus.finished => (
        'Selesai',
        'Setoran selesai',
        BadgeTone.neutral,
      ),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: EduColors.page,
        body: SafeArea(
          child: Column(
            children: [
              ScheduleAppBar(
                title: 'Detail jadwal',
                subtitle: '${schedule.code} · $statusLabel',
                onBack: _close,
              ),
              Expanded(
                child: ScheduleScrollBody(
                  onRefresh: _refresh,
                  children: _gone
                      ? const [
                          Text(
                            'Jadwal ini sudah tidak ada. Mungkin sudah dibatalkan '
                            'dari perangkat lain.',
                            style: ScheduleText.bodyM,
                          ),
                        ]
                      : [
                          ScheduleForestCard(
                            children: [
                              ScheduleBadge(badgeLabel, tone: badgeTone),
                              Text(
                                '${schedule.date.day}',
                                style: ScheduleText.metric,
                              ),
                              Text(
                                ScheduleDates.monthYear(schedule.date),
                                style: ScheduleText.h2,
                              ),
                              Text(
                                schedule.dayAndTime,
                                style: ScheduleText.bodyL,
                              ),
                            ],
                          ),
                          ScheduleListRow(
                            icon: ScheduleIcons.mapPin,
                            title: schedule.placeTitle,
                            subtitle: schedule.placeSubtitle,
                            status:
                                '${schedule.recipientName} · ${schedule.phone}',
                            statusColor: EduColors.muted,
                          ),
                          for (final item in schedule.items)
                            ScheduleListRow(
                              icon: ScheduleIcons.book,
                              title: item.name,
                              subtitle: '${item.category} · ${item.condition}',
                              status: item.handling,
                            ),
                          if (schedule.notes.isNotEmpty)
                            Text(
                              'Catatan: ${schedule.notes}',
                              style: ScheduleText.bodyM,
                            ),
                          Text(
                            schedule.isCourier
                                ? 'Kurir akan menghubungi 15–30 menit sebelum '
                                      'tiba. Kemas barang sebelum sesi dimulai.'
                                : 'Bawa barang dalam kondisi bersih. Tunjukkan '
                                      'detail jadwal ini kepada petugas.',
                            style: ScheduleText.bodyM,
                          ),
                          if (schedule.status == ScheduleStatus.locked)
                            Text(
                              'Jadwal tidak dapat diubah atau dibatalkan kurang '
                              'dari 12 jam sebelum sesi dimulai.',
                              style: ScheduleText.caption.copyWith(
                                color: EduColors.warning,
                              ),
                            ),
                          if (schedule.canCancel)
                            ScheduleButton(
                              label: 'Batalkan jadwal',
                              intent: ButtonIntent.danger,
                              loading: _cancelling,
                              onPressed: _cancelling ? null : _cancel,
                            ),
                        ],
                ),
              ),
              if (!_gone && schedule.canEdit)
                ScheduleStickyAction(
                  child: ScheduleButton(
                    label: 'Ubah jadwal',
                    intent: ButtonIntent.secondary,
                    onPressed: _cancelling ? null : _edit,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

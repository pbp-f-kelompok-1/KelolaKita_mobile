import 'package:material_ui/material_ui.dart';

import '../education/education_theme.dart';
import 'schedule_api.dart';
import 'schedule_form_page.dart';
import 'schedule_models.dart';
import 'widgets/schedule_widgets.dart';

/// Nama rute untuk semua layar alur buat/ubah jadwal (pilih barang → form),
/// agar alur bisa ditutup sekaligus tanpa menyentuh layar di bawahnya.
const scheduleFlowRouteName = 'schedule-flow';

/// Nama tahap pada [ScheduleStepIndicator] alur buat/ubah jadwal.
const scheduleFlowSteps = ['Barang', 'Jadwal'];

/// Membuka alur buat jadwal, atau ubah [editing], mulai dari pilih barang.
///
/// Mengembalikan [Schedule] hasil simpan, atau `null` bila dibatalkan.
Future<Schedule?> openScheduleFlow(
  BuildContext context, {
  required ScheduleRepository repository,
  Schedule? editing,
}) => Navigator.of(context).push<Schedule>(
  MaterialPageRoute(
    settings: const RouteSettings(name: scheduleFlowRouteName),
    builder: (_) =>
        ScheduleItemPickerPage(repository: repository, editing: editing),
  ),
);

/// Menutup seluruh alur buat/ubah jadwal dan kembali ke layar asalnya.
void closeScheduleFlow(BuildContext context) =>
    Navigator.of(context)
        .popUntil((route) => route.settings.name != scheduleFlowRouteName);

/// Langkah 1 dari 2: memilih barang yang sudah lolos pemeriksaan.
///
/// Setelah barang dipilih, [ScheduleFormPage] mengisi lokasi dan waktu
/// setoran memakai opsi yang sudah dimuat di sini.
class ScheduleItemPickerPage extends StatefulWidget {
  const ScheduleItemPickerPage({
    super.key,
    required this.repository,
    this.editing,
  });

  final ScheduleRepository repository;
  final Schedule? editing;

  @override
  State<ScheduleItemPickerPage> createState() => _ScheduleItemPickerPageState();
}

class _ScheduleItemPickerPageState extends State<ScheduleItemPickerPage> {
  ScheduleOptions? _options;
  ScheduleException? _loadError;
  final Set<String> _selected = {};
  String? _hint;

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.editing?.items.map((item) => item.id) ?? []);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final options = await widget.repository.options(
        editingId: widget.editing?.id,
      );
      if (!mounted) return;
      setState(() {
        _options = options;
        _selected.retainAll(options.items.map((item) => item.id));
        if (_selected.isEmpty && options.items.length == 1) {
          _selected.add(options.items.single.id);
        }
      });
    } on ScheduleException catch (error) {
      if (!mounted) return;
      if (error.requiresLogin) return closeScheduleFlowForLogin(context);
      setState(() => _loadError = error);
    }
  }

  void _toggle(ScheduleItem item) => setState(() {
    if (!_selected.remove(item.id)) _selected.add(item.id);
    _hint = null;
  });

  Future<void> _continue(ScheduleOptions options) async {
    if (_selected.isEmpty) {
      setState(() => _hint = 'Pilih minimal satu barang untuk dijadwalkan.');
      return;
    }
    final saved = await Navigator.of(context).push<Schedule>(
      MaterialPageRoute(
        settings: const RouteSettings(name: scheduleFlowRouteName),
        builder: (_) => ScheduleFormPage(
          repository: widget.repository,
          editing: widget.editing,
          // Urutan mengikuti daftar, bukan urutan ketukan.
          itemIds: [
            for (final item in options.items)
              if (_selected.contains(item.id)) item.id,
          ],
          options: options,
        ),
      ),
    );
    if (saved != null && mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final count = _selected.length;
    return Scaffold(
      backgroundColor: EduColors.page,
      body: SafeArea(
        child: Column(
          children: [
            ScheduleAppBar(
              title: widget.editing == null ? 'Pilih barang' : 'Ubah barang',
              subtitle: 'Barang mana yang mau disetor?',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            const ScheduleStepIndicator(steps: scheduleFlowSteps, current: 0),
            Expanded(
              child: ScheduleScrollBody(
                onRefresh: _load,
                children: options == null
                    ? _buildLoadState()
                    : _buildItems(options),
              ),
            ),
            ScheduleStickyAction(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_hint != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _hint!,
                        style: ScheduleText.caption.copyWith(
                          color: EduColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  ScheduleButton(
                    label: count == 0
                        ? 'Lanjut isi jadwal'
                        : 'Lanjut isi jadwal ($count barang)',
                    onPressed: options == null || options.items.isEmpty
                        ? null
                        : () => _continue(options),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildLoadState() {
    final error = _loadError;
    if (error == null) {
      return const [
        Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(color: EduColors.lime),
          ),
        ),
      ];
    }
    return [
      Text(error.message, style: ScheduleText.bodyM),
      ScheduleButton(
        label: 'Coba lagi',
        intent: ButtonIntent.secondary,
        onPressed: _load,
      ),
    ];
  }

  List<Widget> _buildItems(ScheduleOptions options) {
    if (options.items.isEmpty) {
      return const [
        ScheduleListRow(
          icon: ScheduleIcons.book,
          title: 'Belum ada barang siap disetor',
          subtitle: 'Ajukan barang dan tunggu hasil pemeriksaan dulu.',
        ),
      ];
    }
    return [
      const Text(
        'Pilih barang yang sudah lolos pemeriksaan. Setelah itu, tentukan '
        'cara, lokasi, dan waktu setorannya.',
        style: ScheduleText.bodyM,
      ),
      for (final item in options.items)
        ScheduleListRow(
          icon: ScheduleIcons.book,
          imageUrl: item.imageUrl,
          title: item.name,
          subtitle: '${item.category} · ${item.condition}',
          status: _selected.contains(item.id)
              ? 'Dipilih · ${item.handling}'
              : 'Ketuk untuk memilih · ${item.handling}',
          statusColor: _selected.contains(item.id)
              ? EduColors.success
              : EduColors.muted,
          trailing: ListRowTrailing.check,
          selected: _selected.contains(item.id),
          onTap: () => _toggle(item),
        ),
    ];
  }
}

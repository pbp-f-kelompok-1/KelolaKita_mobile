import 'package:material_ui/material_ui.dart';

import '../education/education_theme.dart';
import 'schedule_api.dart';
import 'schedule_item_picker_page.dart';
import 'schedule_models.dart';
import 'widgets/schedule_widgets.dart';

/// Langkah 2 dari 2 (`Flutter/Jadwal/Tambah`): membuat jadwal baru, atau
/// mengubah [editing], untuk barang [itemIds] yang dipilih di
/// [ScheduleItemPickerPage]. Mengembalikan [Schedule] hasil simpan lewat
/// `Navigator.pop`; kembali tanpa hasil berarti pengguna ingin mengubah barang.
///
/// Selain field pada desain (titik setoran, tanggal, waktu, catatan), form
/// memuat field yang diwajibkan API: cara setor, alamat penjemputan (kurir),
/// serta nama dan nomor HP penerima.
class ScheduleFormPage extends StatefulWidget {
  const ScheduleFormPage({
    super.key,
    required this.repository,
    required this.itemIds,
    this.options,
    this.editing,
  });

  final ScheduleRepository repository;
  final Schedule? editing;

  /// Barang terpilih dari langkah 1.
  final List<String> itemIds;

  /// Opsi yang sudah dimuat langkah 1; `null` berarti dimuat ulang di sini.
  final ScheduleOptions? options;

  @override
  State<ScheduleFormPage> createState() => _ScheduleFormPageState();
}

class _ScheduleFormPageState extends State<ScheduleFormPage> {
  final _recipient = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();

  ScheduleOptions? _options;
  ScheduleException? _loadError;
  bool _submitting = false;

  final Set<String> _itemIds = {};
  String? _method;
  String? _locationId;
  String? _date;
  String? _session;
  Map<String, String> _errors = {};

  /// Pesan tingkat form, tampil tepat di atas tombol aksi (bukan snackbar,
  /// yang akan menutupi tombol sticky).
  String? _formError;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    _itemIds.addAll(widget.itemIds);
    final editing = widget.editing;
    if (editing != null) {
      _method = editing.method;
      _locationId = editing.location?.id;
      _date = ScheduleDates.iso(editing.date);
      _session = editing.session;
      _recipient.text = editing.recipientName;
      _phone.text = editing.phone;
      _address.text = editing.pickupAddress;
      _notes.text = editing.notes;
    }
    final options = widget.options;
    if (options == null) {
      _loadOptions();
    } else {
      _options = options;
      _applyDefaults(options);
    }
  }

  @override
  void dispose() {
    _recipient.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() => _loadError = null);
    try {
      final options = await widget.repository.options(
        editingId: widget.editing?.id,
      );
      if (!mounted) return;
      setState(() {
        _options = options;
        _applyDefaults(options);
      });
    } on ScheduleException catch (error) {
      if (!mounted) return;
      if (error.requiresLogin) return closeScheduleFlowForLogin(context);
      setState(() => _loadError = error);
    }
  }

  /// Isi pilihan awal yang masuk akal, dan buang pilihan yang tak lagi valid.
  void _applyDefaults(ScheduleOptions options) {
    // Barang yang tak lagi siap disetor (mis. setelah muat ulang) dibuang;
    // bila habis, validasi mengarahkan pengguna kembali ke langkah 1.
    _itemIds.retainAll(options.items.map((item) => item.id));
    _method ??= options.methods.isEmpty ? null : options.methods.first.value;
    if (!options.locations.any((location) => location.id == _locationId)) {
      _locationId = options.locations.length == 1
          ? options.locations.single.id
          : null;
    }
    final date = _dateOption(options, _date);
    if (date == null || !date.hasAvailableSlot) {
      _date = options.dates
          .where((option) => option.hasAvailableSlot)
          .firstOrNull
          ?.iso;
    }
    _ensureSessionAvailable(options);
  }

  void _ensureSessionAvailable(ScheduleOptions options) {
    final slots = _dateOption(options, _date)?.slots ?? const {};
    if (slots[_session]?.available ?? false) return;
    _session = options.sessions
        .where((session) => slots[session.value]?.available ?? false)
        .firstOrNull
        ?.value;
  }

  static DateOption? _dateOption(ScheduleOptions options, String? iso) =>
      options.dates.where((option) => option.iso == iso).firstOrNull;

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors = {..._errors}..remove(field));
    }
  }

  Map<String, String> _validate() => {
    if (_itemIds.isEmpty)
      'barang': 'Barang terpilih tidak lagi tersedia. Ubah pilihan barang.',
    if (_method == null) 'metode': 'Pilih cara setor.',
    if (_method == ScheduleMethods.dropOff && _locationId == null)
      'lokasi_mitra': 'Pilih titik setoran.',
    if (_method == ScheduleMethods.courier && _address.text.trim().isEmpty)
      'alamat_penjemputan': 'Alamat penjemputan wajib diisi.',
    if (_date == null) 'tanggal': 'Pilih tanggal setoran.',
    if (_session == null) 'sesi': 'Pilih waktu setoran.',
    if (_recipient.text.trim().isEmpty)
      'nama_penerima': 'Nama penerima wajib diisi.',
    if (_phone.text.trim().isEmpty) 'nomor_hp': 'Nomor HP wajib diisi.',
  };

  Future<void> _submit() async {
    final errors = _validate();
    setState(() {
      _errors = errors;
      _formError = errors.isEmpty
          ? null
          : 'Periksa kembali isian yang ditandai.';
    });
    if (errors.isNotEmpty) return;
    final draft = ScheduleDraft(
      itemIds: _itemIds.toList(),
      method: _method!,
      date: _date!,
      session: _session!,
      recipientName: _recipient.text.trim(),
      phone: _phone.text.trim(),
      pickupAddress: _address.text.trim(),
      locationId: _locationId,
      notes: _notes.text.trim(),
    );
    setState(() {
      _submitting = true;
      _formError = null;
    });
    try {
      final editing = widget.editing;
      final saved = editing == null
          ? await widget.repository.create(draft)
          : await widget.repository.update(editing.id, draft);
      if (mounted) Navigator.of(context).pop(saved);
    } on ScheduleException catch (error) {
      if (!mounted) return;
      await _handleSubmitError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleSubmitError(ScheduleException error) async {
    if (error.requiresLogin) return closeScheduleFlowForLogin(context);
    if (error.uncertain) {
      setState(
        () => _formError =
            'Koneksi terputus. Cek daftar jadwal sebelum mengirim ulang.',
      );
      return;
    }
    switch (error.code) {
      case 'session_full':
        setState(() {
          _errors = {'sesi': error.message};
          _formError = error.message;
        });
        await _loadOptions();
      case 'change_window_closed':
        showScheduleSnack(context, error.message);
        closeScheduleFlow(context);
      case 'validation_error':
        setState(() {
          _errors = {
            for (final entry in error.fieldErrors.entries)
              entry.key: entry.value.first,
          };
          _formError = error.message;
        });
      default:
        setState(() => _formError = error.message);
    }
  }

  Future<void> _pickMethod(ScheduleOptions options) async {
    final value = await showScheduleOptionSheet<String>(
      context,
      title: 'Cara setor',
      selected: _method,
      options: [
        for (final method in options.methods)
          ScheduleSheetOption(
            value: method.value,
            title: method.label,
            subtitle: method.description,
          ),
      ],
    );
    if (value == null || !mounted) return;
    setState(() {
      _method = value;
      _errors = {..._errors}
        ..remove('metode')
        ..remove('lokasi_mitra')
        ..remove('alamat_penjemputan');
    });
  }

  Future<void> _pickLocation(ScheduleOptions options) async {
    final value = await showScheduleOptionSheet<String>(
      context,
      title: 'Titik setoran',
      selected: _locationId,
      options: [
        for (final location in options.locations)
          ScheduleSheetOption(
            value: location.id,
            title: location.name,
            subtitle: '${location.area} · ${location.openHours}',
          ),
      ],
    );
    if (value == null || !mounted) return;
    setState(() => _locationId = value);
    _clearError('lokasi_mitra');
  }

  Future<void> _pickDate(ScheduleOptions options) async {
    final value = await showScheduleOptionSheet<String>(
      context,
      title: 'Tanggal setoran',
      selected: _date,
      options: [
        for (final date in options.dates)
          ScheduleSheetOption(
            value: date.iso,
            title: date.label,
            subtitle: _slotSummary(options, date),
            enabled: date.hasAvailableSlot,
          ),
      ],
    );
    if (value == null || !mounted) return;
    setState(() {
      _date = value;
      _ensureSessionAvailable(options);
      _errors = {..._errors}
        ..remove('tanggal')
        ..remove('sesi');
    });
  }

  Future<void> _pickSession(ScheduleOptions options) async {
    final slots = _dateOption(options, _date)?.slots ?? const {};
    final value = await showScheduleOptionSheet<String>(
      context,
      title: 'Waktu setoran',
      selected: _session,
      options: [
        for (final session in options.sessions)
          ScheduleSheetOption(
            value: session.value,
            title: '${session.label} · ${session.time}',
            subtitle: _slotLabel(slots[session.value]),
            enabled: slots[session.value]?.available ?? false,
          ),
      ],
    );
    if (value == null || !mounted) return;
    setState(() => _session = value);
    _clearError('sesi');
  }

  static String _slotLabel(SessionSlot? slot) {
    if (slot == null) return 'Tidak tersedia';
    if (slot.passed) return 'Sudah lewat';
    if (slot.remaining <= 0) return 'Penuh';
    return 'Sisa ${slot.remaining} slot';
  }

  static String _slotSummary(ScheduleOptions options, DateOption date) => [
    for (final session in options.sessions)
      '${session.label}: ${_slotLabel(date.slots[session.value]).toLowerCase()}',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final options = _options;
    return Scaffold(
      backgroundColor: EduColors.page,
      body: SafeArea(
        child: Column(
          children: [
            ScheduleAppBar(
              title: _isEditing ? 'Ubah jadwal' : 'Buat jadwal',
              subtitle: 'Pilih lokasi dan waktu setoran.',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            const ScheduleStepIndicator(steps: scheduleFlowSteps, current: 1),
            Expanded(
              child: options == null
                  ? _buildLoadState()
                  : ScheduleScrollBody(children: _buildForm(options)),
            ),
            ScheduleStickyAction(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_formError != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _formError!,
                        style: ScheduleText.caption.copyWith(
                          color: EduColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  ScheduleButton(
                    label: _isEditing
                        ? 'Simpan perubahan'
                        : 'Konfirmasi jadwal',
                    loading: _submitting,
                    onPressed: options == null || _submitting ? null : _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadState() {
    final error = _loadError;
    return ScheduleScrollBody(
      children: [
        if (error == null)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: EduColors.lime),
            ),
          )
        else ...[
          Text(error.message, style: ScheduleText.bodyM),
          ScheduleButton(
            label: 'Coba lagi',
            intent: ButtonIntent.secondary,
            onPressed: _loadOptions,
          ),
        ],
      ],
    );
  }

  List<Widget> _buildForm(ScheduleOptions options) {
    final method = options.methods
        .where((option) => option.value == _method)
        .firstOrNull;
    final location = options.locations
        .where((option) => option.id == _locationId)
        .firstOrNull;
    final date = _dateOption(options, _date);
    final session = options.sessions
        .where((option) => option.value == _session)
        .firstOrNull;

    return [
      ..._buildItems(options),
      ScheduleSelectField(
        label: 'Cara setor',
        value: method?.label,
        placeholder: 'Pilih cara setor',
        error: _errors['metode'],
        onTap: () => _pickMethod(options),
      ),
      if (_method == ScheduleMethods.dropOff)
        ScheduleSelectField(
          label: 'Titik setoran',
          value: location?.name,
          placeholder: options.locations.isEmpty
              ? 'Belum ada titik setoran aktif'
              : 'Pilih titik setoran',
          error: _errors['lokasi_mitra'],
          onTap: options.locations.isEmpty
              ? null
              : () => _pickLocation(options),
        )
      else
        ScheduleTextField(
          label: 'Alamat penjemputan',
          controller: _address,
          hint: 'Jalan, nomor rumah, RT/RW, patokan',
          error: _errors['alamat_penjemputan'],
          maxLength: 255,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _clearError('alamat_penjemputan'),
        ),
      ScheduleSelectField(
        label: 'Tanggal setoran',
        value: date == null ? null : ScheduleDates.full(date.date),
        placeholder: 'Pilih tanggal setoran',
        error: _errors['tanggal'],
        showChevron: false,
        onTap: () => _pickDate(options),
      ),
      ScheduleSelectField(
        label: 'Waktu setoran',
        value: session == null ? null : '${session.label} · ${session.time}',
        placeholder: 'Pilih waktu setoran',
        error: _errors['sesi'],
        onTap: () => _pickSession(options),
      ),
      ScheduleTextField(
        label: 'Nama penerima',
        controller: _recipient,
        hint: 'Nama yang bisa dihubungi petugas',
        error: _errors['nama_penerima'],
        maxLength: 150,
        textInputAction: TextInputAction.next,
        onChanged: (_) => _clearError('nama_penerima'),
      ),
      ScheduleTextField(
        label: 'Nomor HP',
        controller: _phone,
        hint: '08123456789',
        error: _errors['nomor_hp'],
        keyboardType: TextInputType.phone,
        maxLength: 20,
        textInputAction: TextInputAction.next,
        onChanged: (_) => _clearError('nomor_hp'),
      ),
      ScheduleTextField(
        label: 'Catatan untuk petugas',
        controller: _notes,
        hint: 'Tambahkan catatan bila diperlukan.',
        error: _errors['notes'],
        multiline: true,
        maxLength: 255,
      ),
      Text(
        method?.infoBody ??
            'Pastikan barang dapat dibawa sesuai waktu yang dipilih.',
        style: ScheduleText.caption,
      ),
    ];
  }

  /// Ringkasan barang dari langkah 1 (bukan daftar lengkap), dengan jalan
  /// kembali untuk mengubahnya.
  List<Widget> _buildItems(ScheduleOptions options) {
    final error = _errors['barang'];
    final items = options.items
        .where((item) => _itemIds.contains(item.id))
        .toList(growable: false);
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Barang yang disetor',
            style: ScheduleText.labelM.copyWith(
              color: error == null ? EduColors.text : EduColors.danger,
            ),
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 8),
            ScheduleListRow(
              icon: ScheduleIcons.book,
              imageUrl: items.first.imageUrl,
              title: '${items.length} barang akan disetor',
              subtitle: itemNamesSummary(items),
              status: handlingSummary(items),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: ScheduleText.caption.copyWith(color: EduColors.danger),
            ),
          ],
          const SizedBox(height: 12),
          ScheduleButton(
            label: 'Ubah pilihan barang',
            intent: ButtonIntent.secondary,
            onPressed: _submitting
                ? null
                : () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    ];
  }

  /// Nama barang yang diringkas: dua nama pertama, sisanya "+N lainnya".
  @visibleForTesting
  static String itemNamesSummary(List<ScheduleItem> items, {int shown = 2}) {
    final names = items.take(shown).map((item) => item.name).join(', ');
    final rest = items.length - shown;
    return rest > 0 ? '$names +$rest lainnya' : names;
  }

  /// Rincian kategori penanganan, mis. "2 Recycle · 1 Reuse".
  @visibleForTesting
  static String handlingSummary(List<ScheduleItem> items) {
    final counts = <String, int>{};
    for (final item in items) {
      counts[item.handling] = (counts[item.handling] ?? 0) + 1;
    }
    return counts.entries.map((e) => '${e.value} ${e.key}').join(' · ');
  }
}

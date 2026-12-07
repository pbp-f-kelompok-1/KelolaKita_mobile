import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../education_api.dart';
import '../education_models.dart';
import '../education_theme.dart';
import '../widgets/education_widgets.dart';

class EventFormPage extends StatefulWidget {
  const EventFormPage({
    super.key,
    required this.api,
    this.event,
    this.onPickImage,
    this.mapTileProvider,
  });

  final EducationApi api;
  final EducationEvent? event;
  final Future<PickedEducationImage?> Function()? onPickImage;
  final TileProvider? mapTileProvider;

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final MapController _mapController = MapController();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late DateTime _startAt;
  DateTime? _endAt;
  late bool _isPublished;
  String? _locationId;
  PickedEducationImage? _pickedImage;
  bool _mapReady = false;

  List<EducationLocationOption> _locations = const [];
  bool _loadingLocations = true;
  String? _locationsError;
  bool _submitting = false;
  String? _serverError;

  bool get _isEditing => widget.event != null;

  EducationLocationOption? get _selectedLocation {
    final id = _locationId;
    if (id == null) return null;
    for (final loc in _locations) {
      if (loc.id == id) return loc;
    }
    return null;
  }

  void _syncMapCamera(EducationLocationOption? loc) {
    if (!_mapReady || loc == null || !loc.hasCoordinates) return;
    _mapController.move(LatLng(loc.latitude!, loc.longitude!), 15);
  }

  Future<void> _pickImage() async {
    final picked = await (widget.onPickImage ?? pickEducationImage)();
    if (picked != null && mounted) {
      setState(() => _pickedImage = picked);
    }
  }

  @override
  void initState() {
    super.initState();
    final item = widget.event;
    _titleController = TextEditingController(text: item?.title ?? '');
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    _startAt =
        item?.startAt.toLocal() ?? DateTime.now().add(const Duration(days: 1));
    _endAt = item?.endAt?.toLocal();
    _isPublished = item?.isPublished ?? true;
    _locationId = item?.locationId;
    _loadLocations();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    setState(() {
      _loadingLocations = true;
      _locationsError = null;
    });
    try {
      final list = await widget.api.fetchStaffLocations(
        includeId: widget.event?.locationId,
      );
      if (!mounted) return;
      setState(() {
        _locations = list;
        if (_locationId == null ||
            !list.any((element) => element.id == _locationId)) {
          _locationId = list.isNotEmpty ? list.first.id : null;
        }
        _loadingLocations = false;
      });
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _syncMapCamera(_selectedLocation),
      );
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _locationsError = error.message;
        _loadingLocations = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locationsError = 'Daftar lokasi belum bisa dimuat.';
        _loadingLocations = false;
      });
    }
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return null;
    return DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? initial.hour,
      time?.minute ?? initial.minute,
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_endAt != null && _endAt!.isBefore(_startAt)) {
      setState(() {
        _serverError =
            'Waktu selesai tidak boleh lebih awal daripada waktu mulai.';
      });
      return;
    }
    if (_locationId == null || _locationId!.isEmpty) {
      setState(() => _serverError = 'Pilih lokasi agenda terlebih dahulu.');
      return;
    }

    setState(() {
      _submitting = true;
      _serverError = null;
    });
    final payload = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'start_at': _startAt.toUtc().toIso8601String(),
      'end_at': _endAt?.toUtc().toIso8601String(),
      'location': _locationId,
      'is_published': _isPublished,
    };

    try {
      if (_isEditing) {
        await widget.api.updateEvent(
          widget.event!.id,
          payload,
          image: _pickedImage,
        );
      } else {
        await widget.api.createEvent(payload, image: _pickedImage);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _serverError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _serverError = 'Agenda belum dapat disimpan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: eduAppBar(_isEditing ? 'Ubah Agenda' : 'Tambah Agenda'),
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: eduResponsivePadding(
              constraints.maxWidth,
              top: 16,
              bottom: 32,
              maxWidth: kEduMaxReadingWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleController,
              maxLength: 200,
              style: const TextStyle(color: EduColors.text),
              decoration: eduInputDecoration('Nama agenda').copyWith(
                counterText: '',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama agenda wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              style: const TextStyle(color: EduColors.text),
              decoration: eduInputDecoration('Deskripsi (opsional)'),
            ),
            const SizedBox(height: 14),
            if (_loadingLocations)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(color: EduColors.primaryButton),
              )
            else if (_locationsError != null)
              EduErrorState(
                message: _locationsError!,
                onRetry: _loadLocations,
              )
            else if (_locations.isEmpty)
              const EduEmptyState(
                icon: LucideIcons.mapPinOff,
                title: 'Belum ada lokasi aktif',
                subtitle: 'Tambahkan lokasi aktif sebelum membuat agenda.',
              )
            else
              DropdownButtonFormField<String>(
                key: ValueKey(_locationId),
                initialValue: _locationId,
                isExpanded: true,
                dropdownColor: EduColors.surface,
                style: const TextStyle(color: EduColors.text),
                decoration: eduInputDecoration('Lokasi'),
                items: [
                  for (final loc in _locations)
                    DropdownMenuItem(
                      value: loc.id,
                      child: Text(
                        '${loc.name} (${loc.categoryLabel})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _locationId = value);
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _syncMapCamera(_selectedLocation),
                  );
                },
              ),
            const SizedBox(height: 14),
            EduImageUploadCard(
              title: 'Unggah Foto Agenda',
              helperText:
                  'Opsional. Format JPG/PNG/WebP maks. 5 MB. Foto kegiatan bawaan dipakai bila kosong.',
              fallbackAsset: kAgendaFallbackAsset,
              existingImageUrl: widget.event?.coverUrl ?? '',
              pickedImage: _pickedImage,
              enabled: !_submitting,
              onPick: _pickImage,
              onClear: () => setState(() => _pickedImage = null),
            ),
            if (_selectedLocation != null) ...[
              const SizedBox(height: 14),
              _LocationMapPreviewCard(
                location: _selectedLocation!,
                mapController: _mapController,
                tileProvider: widget.mapTileProvider,
                onMapReady: () {
                  _mapReady = true;
                  _syncMapCamera(_selectedLocation);
                },
              ),
            ],
            const SizedBox(height: 14),
            Card(
              color: EduColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(EduRadii.inner),
                side: const BorderSide(color: EduColors.line),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      LucideIcons.calendarCheck,
                      color: EduColors.lime,
                      size: 20,
                    ),
                    title: const Text(
                      'Mulai',
                      style: TextStyle(color: EduColors.text, fontSize: 14),
                    ),
                    subtitle: Text(
                      formatEduDateTime(_startAt),
                      style: const TextStyle(
                        color: EduColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      LucideIcons.calendarClock,
                      color: EduColors.muted,
                      size: 20,
                    ),
                    onTap: () async {
                      final picked = await _pickDateTime(_startAt);
                      if (picked != null && mounted) {
                        setState(() => _startAt = picked);
                      }
                    },
                  ),
                  const Divider(color: EduColors.line, height: 1),
                  ListTile(
                    leading: const Icon(
                      LucideIcons.calendarX,
                      color: EduColors.lime,
                      size: 20,
                    ),
                    title: const Text(
                      'Selesai (opsional)',
                      style: TextStyle(color: EduColors.text, fontSize: 14),
                    ),
                    subtitle: Text(
                      _endAt == null
                          ? 'Belum ditentukan'
                          : formatEduDateTime(_endAt!),
                      style: const TextStyle(
                        color: EduColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: _endAt != null
                        ? IconButton(
                            tooltip: 'Hapus waktu selesai',
                            icon: const Icon(
                              LucideIcons.x,
                              color: EduColors.muted,
                              size: 18,
                            ),
                            onPressed: () => setState(() => _endAt = null),
                          )
                        : const Icon(
                            LucideIcons.calendarClock,
                            color: EduColors.muted,
                            size: 20,
                          ),
                    onTap: () async {
                      final picked = await _pickDateTime(_endAt ?? _startAt);
                      if (picked != null && mounted) {
                        setState(() => _endAt = picked);
                      }
                    },
                  ),
                  const Divider(color: EduColors.line, height: 1),
                  SwitchListTile(
                    value: _isPublished,
                    activeThumbColor: EduColors.primaryButton,
                    title: const Text(
                      'Terbitkan agenda',
                      style: TextStyle(
                        color: EduColors.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onChanged: (value) => setState(() => _isPublished = value),
                  ),
                ],
              ),
            ),
                const SizedBox(height: 20),
                if (_serverError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: EduColors.dangerSoft,
                      borderRadius: BorderRadius.circular(EduRadii.inner),
                      border: Border.all(
                        color: EduColors.danger.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _serverError!,
                      style: const TextStyle(
                        color: EduColors.danger,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                FilledButton(
                  onPressed:
                      _submitting || _loadingLocations || _locations.isEmpty
                      ? null
                      : _submit,
                  style: eduPrimaryButtonStyle(),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: EduColors.onAccent,
                          ),
                        )
                      : Text(_isEditing ? 'Simpan perubahan' : 'Simpan agenda'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationMapPreviewCard extends StatelessWidget {
  const _LocationMapPreviewCard({
    required this.location,
    required this.mapController,
    required this.onMapReady,
    this.tileProvider,
  });

  final EducationLocationOption location;
  final MapController mapController;
  final VoidCallback onMapReady;
  final TileProvider? tileProvider;

  @override
  Widget build(BuildContext context) {
    final hasCoords = location.hasCoordinates;
    final point = hasCoords
        ? LatLng(location.latitude!, location.longitude!)
        : null;

    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.inner),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(LucideIcons.mapPin, color: EduColors.lime, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pratinjau Lokasi (Modul Lokasi)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: EduColors.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (point != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 156,
                  child: FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      initialCenter: point,
                      initialZoom: 15,
                      onMapReady: onMapReady,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.yourcompany.kelolakita',
                        tileProvider: tileProvider,
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: EduColors.primaryButton,
                              size: 36,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: EduColors.raised,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(LucideIcons.mapPinOff, color: EduColors.muted, size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Koordinat peta belum tersedia untuk lokasi ini.',
                        style: TextStyle(fontSize: 12, color: EduColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Text(
              location.name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: EduColors.text,
              ),
            ),
            if (location.address.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                location.address,
                style: const TextStyle(fontSize: 12, color: EduColors.muted),
              ),
            ],
            if (location.cityLabel.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                location.cityLabel,
                style: const TextStyle(fontSize: 11, color: EduColors.control),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

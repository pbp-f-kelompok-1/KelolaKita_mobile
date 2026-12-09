import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../education_api.dart';
import '../education_models.dart';
import '../education_theme.dart';
import '../widgets/education_widgets.dart';

class DistributionFormPage extends StatefulWidget {
  const DistributionFormPage({
    super.key,
    required this.api,
    this.entry,
    this.onPickImage,
  });

  final EducationApi api;
  final EducationDistribution? entry;
  final Future<PickedEducationImage?> Function()? onPickImage;

  @override
  State<DistributionFormPage> createState() => _DistributionFormPageState();
}

class _DistributionFormPageState extends State<DistributionFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _itemNameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _quantityController;

  late String _status;
  String? _destinationId;
  DateTime? _distributedAt;
  PickedEducationImage? _pickedImage;

  List<EducationLocationOption> _destinations = const [];
  bool _loadingDestinations = true;
  String? _destinationsError;
  bool _submitting = false;
  String? _serverError;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final item = widget.entry;
    _itemNameController = TextEditingController(text: item?.itemName ?? '');
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    _quantityController = TextEditingController(text: '${item?.quantity ?? 1}');
    final validStatus = kDistributionStatuses.any(
      (s) => s.value == item?.status,
    );
    _status = validStatus ? item!.status : kDistributionStatuses.first.value;
    _destinationId = item?.destinationId;
    _distributedAt = item?.distributedAt?.toLocal();
    _loadDestinations();
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _descriptionController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _loadDestinations() async {
    setState(() {
      _loadingDestinations = true;
      _destinationsError = null;
    });
    try {
      final list = await widget.api.fetchStaffLocations(
        partnersOnly: true,
        includeId: widget.entry?.destinationId,
      );
      if (!mounted) return;
      setState(() {
        _destinations = list;
        if (_destinationId == null ||
            !list.any((element) => element.id == _destinationId)) {
          _destinationId = list.isNotEmpty ? list.first.id : null;
        }
        _loadingDestinations = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _destinationsError = error.message;
        _loadingDestinations = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _destinationsError = 'Daftar tujuan mitra belum bisa dimuat.';
        _loadingDestinations = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final picked = await (widget.onPickImage ?? pickEducationImage)();
    if (picked != null && mounted) {
      setState(() => _pickedImage = picked);
    }
  }

  Future<void> _pickDate() async {
    final initial = _distributedAt ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _distributedAt = picked);
    }
  }

  String? _formatIsoDate(DateTime? date) {
    if (date == null) return null;
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_destinationId == null || _destinationId!.isEmpty) {
      setState(
        () => _serverError = 'Pilih tujuan panti asuhan atau komunitas.',
      );
      return;
    }
    if (_status == 'delivered' && _distributedAt == null) {
      setState(() {
        _serverError =
            'Tanggal penyaluran wajib diisi untuk status Tersalurkan.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _serverError = null;
    });
    final payload = <String, dynamic>{
      'item_name': _itemNameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'quantity': int.parse(_quantityController.text.trim()),
      'destination': _destinationId,
      'status': _status,
      'distributed_at': _formatIsoDate(_distributedAt),
    };

    try {
      if (_isEditing) {
        await widget.api.updateDistribution(
          widget.entry!.id,
          payload,
          image: _pickedImage,
        );
      } else {
        await widget.api.createDistribution(payload, image: _pickedImage);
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
        _serverError = 'Catatan penyaluran belum dapat disimpan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: eduAppBar(_isEditing ? 'Ubah Penyaluran' : 'Tambah Penyaluran'),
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
                  controller: _itemNameController,
                  maxLength: 200,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Nama barang')
                      .copyWith(counterText: ''),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama barang wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Keterangan (opsional)'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Jumlah'),
                  validator: (v) {
                    final parsed = int.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed < 1) {
                      return 'Jumlah minimal 1.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                if (_loadingDestinations)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(
                      color: EduColors.primaryButton,
                    ),
                  )
                else if (_destinationsError != null)
                  EduErrorState(
                    message: _destinationsError!,
                    onRetry: _loadDestinations,
                  )
                else if (_destinations.isEmpty)
                  const EduEmptyState(
                    icon: LucideIcons.usersRound,
                    title: 'Belum ada tujuan mitra',
                    subtitle: 'Tambahkan lokasi Panti Asuhan atau Komunitas aktif terlebih dahulu.',
                  )
                else
                  DropdownButtonFormField<String>(
                    key: ValueKey(_destinationId),
                    initialValue: _destinationId,
                    isExpanded: true,
                    dropdownColor: EduColors.surface,
                    style: const TextStyle(color: EduColors.text),
                    decoration: eduInputDecoration('Tujuan penyaluran'),
                    items: [
                      for (final loc in _destinations)
                        DropdownMenuItem(
                          value: loc.id,
                          child: Text(
                            '${loc.name} (${loc.categoryLabel})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _destinationId = value),
                  ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: ValueKey(_status),
                  initialValue: _status,
                  isExpanded: true,
                  dropdownColor: EduColors.surface,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Status'),
                  items: [
                    for (final item in kDistributionStatuses)
                      DropdownMenuItem(
                        value: item.value,
                        child: Text(
                          item.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _status = value);
                  },
                ),
                const SizedBox(height: 14),
                EduImageUploadCard(
                  title: 'Gambar Pendukung Barang',
                  helperText: 'Opsional. Format JPG/PNG/WebP maks. 5 MB. Gambar bawaan barang dipakai bila kosong.',
                  fallbackAsset: kDistributionFallbackAsset,
                  existingImageUrl: widget.entry?.coverUrl ?? '',
                  pickedImage: _pickedImage,
                  enabled: !_submitting,
                  onPick: _pickImage,
                  onClear: () => setState(() => _pickedImage = null),
                ),
                const SizedBox(height: 14),
                Card(
                  color: EduColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(EduRadii.inner),
                    side: const BorderSide(color: EduColors.line),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      LucideIcons.calendar,
                      color: EduColors.lime,
                      size: 20,
                    ),
                    title: Text(
                      _status == 'delivered'
                          ? 'Tanggal penyaluran (wajib)'
                          : 'Tanggal penyaluran (opsional)',
                      style: const TextStyle(
                        color: EduColors.text,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      _distributedAt == null
                          ? 'Belum dipilih'
                          : formatEduDate(_distributedAt!),
                      style: const TextStyle(
                        color: EduColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: _distributedAt != null
                        ? IconButton(
                            tooltip: 'Hapus tanggal',
                            icon: const Icon(
                              LucideIcons.x,
                              color: EduColors.muted,
                              size: 18,
                            ),
                            onPressed: () =>
                                setState(() => _distributedAt = null),
                          )
                        : const Icon(
                            LucideIcons.calendarClock,
                            color: EduColors.muted,
                            size: 20,
                          ),
                    onTap: _pickDate,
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
                      _submitting ||
                          _loadingDestinations ||
                          _destinations.isEmpty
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
                      : Text(
                          _isEditing ? 'Simpan perubahan' : 'Simpan catatan',
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

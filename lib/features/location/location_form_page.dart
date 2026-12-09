import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

enum DropPointType {
  komunitas,
  bankSampah,
  pantiAsuhan;

  String get label {
    switch (this) {
      case DropPointType.komunitas:
        return 'Komunitas';
      case DropPointType.bankSampah:
        return 'Bank Sampah';
      case DropPointType.pantiAsuhan:
        return 'Panti Asuhan';
    }
  }

  IconData get icon {
    switch (this) {
      case DropPointType.komunitas:
        return Icons.groups_outlined;
      case DropPointType.bankSampah:
        return Icons.recycling_outlined;
      case DropPointType.pantiAsuhan:
        return Icons.home_outlined;
    }
  }
}

class LocationFormPage extends StatefulWidget {
  const LocationFormPage({super.key, this.initial});

  final Map<String, dynamic>? initial;

  @override
  State<LocationFormPage> createState() => _LocationFormPageState();
}

class _LocationFormPageState extends State<LocationFormPage> {
  final _formKey = GlobalKey<FormState>();
  final MapController _mapController = MapController();

  late final TextEditingController _nameController;
  late final TextEditingController _areaController;
  late final TextEditingController _addressController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _openUntilController;

  late DropPointType _selectedType;

  LatLng _pickedLocation = const LatLng(-6.2088, 106.8456);
  bool _loadingLocation = false;
  bool _loadingAddress = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _nameController = TextEditingController(text: i?['name'] ?? '');
    _areaController = TextEditingController(text: i?['area'] ?? '');
    _addressController = TextEditingController(text: i?['address'] ?? '');
    _descriptionController = TextEditingController(
      text: i?['description'] ?? '',
    );
    _openUntilController = TextEditingController(text: i?['openUntil'] ?? '');
    _selectedType = (i?['type'] as DropPointType?) ?? DropPointType.bankSampah;

    if (i?['location'] is LatLng) {
      _pickedLocation = i!['location'] as LatLng;
    } else {
      _useCurrentLocation(silent: true);
    }
  }

  Future<void> _reverseGeocode(LatLng point) async {
    setState(() => _loadingAddress = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?format=jsonv2&lat=${point.latitude}&lon=${point.longitude}'
        '&addressdetails=1&accept-language=id',
      );

      final response = await http
          .get(
            uri,
            headers: {
              'User-Agent': 'com.yourcompany.kelolakita (kontak@contoh.com)',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final address = data['address'] as Map<String, dynamic>?;

      String? str(String key) {
        final v = address?[key];
        return (v is String && v.trim().isNotEmpty) ? v.trim() : null;
      }

      final streetLine = [
        str('house_number'),
        str('road'),
      ].whereType<String>().join(' ');
      final suburb = str('suburb') ?? str('village') ?? str('neighbourhood');
      final city = str('city') ?? str('town') ?? str('county');
      final state = str('state');

      final addressParts = [
        streetLine,
        suburb,
      ].whereType<String>().where((s) => s.trim().isNotEmpty).toList();

      final builtAddress = addressParts.isNotEmpty
          ? addressParts.join(', ')
          : (data['display_name'] as String?);

      final areaParts = [
        city,
        state,
      ].whereType<String>().where((s) => s.trim().isNotEmpty).toList();
      final builtArea = areaParts.join(', ');

      if (!mounted) return;
      setState(() {
        if (builtAddress != null && builtAddress.trim().isNotEmpty) {
          _addressController.text = builtAddress.trim();
        }
        if (builtArea.isNotEmpty && _areaController.text.trim().isEmpty) {
          _areaController.text = builtArea;
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingAddress = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    _openUntilController.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation({bool silent = false}) async {
    setState(() {
      _loadingLocation = true;
      _locationError = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Layanan lokasi tidak aktif.';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Izin lokasi ditolak.';
        }
      }
      if (permission == LocationPermission.deniedForever) {
        throw 'Izin lokasi ditolak permanen. Aktifkan lewat pengaturan.';
      }

      final position = await Geolocator.getCurrentPosition();
      final newLocation = LatLng(position.latitude, position.longitude);
      setState(() {
        _pickedLocation = newLocation;
        _loadingLocation = false;
      });
      _mapController.move(newLocation, 16);
      _reverseGeocode(newLocation);
    } catch (e) {
      setState(() {
        _locationError = silent ? null : e.toString();
        _loadingLocation = false;
      });
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    setState(() => _pickedLocation = point);
    _reverseGeocode(point);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final result = {
      'name': _nameController.text.trim(),
      'area': _areaController.text.trim(),
      'address': _addressController.text.trim(),
      'description': _descriptionController.text.trim(),
      'openUntil': _openUntilController.text.trim(),
      'type': _selectedType,
      'location': _pickedLocation,
    };
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initial != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit titik setoran' : 'Tambah titik setoran'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Jenis titik setoran',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<DropPointType>(
              segments: DropPointType.values
                  .map(
                    (type) => ButtonSegment(
                      value: type,
                      icon: Icon(type.icon, size: 18),
                      label: Text(type.label),
                    ),
                  )
                  .toList(),
              selected: {_selectedType},
              onSelectionChanged: (selection) {
                setState(() => _selectedType = selection.first);
              },
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama lokasi',
                hintText: 'Contoh: Bank Sampah Melati',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama lokasi wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _areaController,
              decoration: const InputDecoration(
                labelText: 'Wilayah',
                hintText: 'Contoh: Tebet, Jakarta Selatan',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Wilayah wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressController,
              decoration: InputDecoration(
                labelText: 'Alamat lengkap',
                hintText: 'Contoh: Jl. Tebet Raya No. 10, RT 05/RW 02',
                border: const OutlineInputBorder(),
                suffixIcon: _loadingAddress
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
                helperText: 'Terisi otomatis saat memilih lokasi di peta.',
              ),
              maxLines: 2,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Alamat wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                hintText: 'Contoh: Menerima sampah plastik, kertas, dan logam.',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _openUntilController,
              decoration: const InputDecoration(
                labelText: 'Buka sampai jam',
                hintText: 'Contoh: 16.00',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Text(
                  'Pilih titik lokasi',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _loadingLocation ? null : _useCurrentLocation,
                  icon: _loadingLocation
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location, size: 18),
                  label: const Text('Lokasi saya'),
                ),
              ],
            ),
            if (_locationError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _locationError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            Text(
              'Ketuk peta untuk menandai lokasi persis.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 240,
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _pickedLocation,
                    initialZoom: 15,
                    onTap: _onMapTap,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.yourcompany.kelolakita',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pickedLocation,
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.location_on,
                            color: theme.colorScheme.primary,
                            size: 36,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Lat: ${_pickedLocation.latitude.toStringAsFixed(5)}, '
              'Lng: ${_pickedLocation.longitude.toStringAsFixed(5)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(isEditing ? 'Simpan perubahan' : 'Simpan lokasi'),
            ),
          ],
        ),
      ),
    );
  }
}

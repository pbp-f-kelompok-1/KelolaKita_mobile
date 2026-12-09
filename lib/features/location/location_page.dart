import '../account/account_header_button.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account/account_controller.dart';
import 'location_form_page.dart';
import 'location_detail_page.dart';

class LocationPage extends StatefulWidget {
  const LocationPage({super.key, this.onOpenProfile, this.accountController});

  final VoidCallback? onOpenProfile;
  final AccountController? accountController;

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _DropPoint {
  final String name;
  final String area;
  final String address;
  final String description;
  final String distance;
  final String openUntil;
  final DropPointType type;
  final LatLng location;

  const _DropPoint({
    required this.name,
    required this.area,
    required this.address,
    required this.description,
    required this.distance,
    required this.openUntil,
    required this.type,
    required this.location,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'area': area,
    'address': address,
    'description': description,
    'distance': distance,
    'openUntil': openUntil,
    'type': type.name,
    'lat': location.latitude,
    'lng': location.longitude,
  };

  factory _DropPoint.fromJson(Map<String, dynamic> json) => _DropPoint(
    name: json['name'] as String,
    area: json['area'] as String,
    address: json['address'] as String? ?? '',
    description: json['description'] as String? ?? '',
    distance: json['distance'] as String,
    openUntil: json['openUntil'] as String,
    type: DropPointType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => DropPointType.bankSampah,
    ),
    location: LatLng(
      (json['lat'] as num).toDouble(),
      (json['lng'] as num).toDouble(),
    ),
  );
}

class _LocationPageState extends State<LocationPage> {
  static const _prefsKey = 'nearby_points_v2';

  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  LatLng? _currentPosition;
  bool _loading = true;
  String? _error;
  int? _selectedIndex;
  String _query = '';
  DropPointType? _typeFilter;

  final List<_DropPoint> _nearbyPoints = [];

  bool get _canManageLocations =>
      widget.accountController?.profile?.role == 'superuser';

  List<int> get _visibleIndexes {
    final q = _query.trim().toLowerCase();
    final result = <int>[];
    for (var i = 0; i < _nearbyPoints.length; i++) {
      final p = _nearbyPoints[i];

      if (_typeFilter != null && p.type != _typeFilter) continue;

      if (q.isNotEmpty &&
          !p.name.toLowerCase().contains(q) &&
          !p.area.toLowerCase().contains(q) &&
          !p.address.toLowerCase().contains(q)) {
        continue;
      }

      result.add(i);
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _loadSavedPoints();
    _determinePosition();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedPoints() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;

    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => _DropPoint.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _nearbyPoints
          ..clear()
          ..addAll(list);
      });
    } catch (_) {}
  }

  Future<void> _savePoints() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_nearbyPoints.map((p) => p.toJson()).toList());
    await prefs.setString(_prefsKey, raw);
  }

  Future<void> _determinePosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _error = 'Location services are disabled.';
          _loading = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _error = 'Location permission denied.';
            _loading = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _error = 'Location permission permanently denied.';
          _loading = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Could not get location: $e';
        _loading = false;
      });
    }
  }

  Future<void> _openAddForm() async {
    if (!_canManageLocations) return;

    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => const LocationFormPage()),
    );

    if (result == null) return;

    final newLocation = result['location'] as LatLng;
    final distanceLabel = _formatDistance(newLocation);

    final newPoint = _DropPoint(
      name: result['name'] as String,
      area: result['area'] as String,
      address: result['address'] as String? ?? '',
      description: result['description'] as String? ?? '',
      openUntil: (result['openUntil'] as String?)?.isNotEmpty == true
          ? result['openUntil'] as String
          : '-',
      type: result['type'] as DropPointType? ?? DropPointType.bankSampah,
      distance: distanceLabel,
      location: newLocation,
    );

    setState(() {
      _nearbyPoints.add(newPoint);
      _selectedIndex = _nearbyPoints.length - 1;
    });
    await _savePoints();

    _mapController.move(newLocation, 16);

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${newPoint.name} ditambahkan')));
    }
  }

  Future<void> _openEditForm(int index) async {
    if (!_canManageLocations) return;

    final point = _nearbyPoints[index];

    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => LocationFormPage(
          initial: {
            'name': point.name,
            'area': point.area,
            'address': point.address,
            'description': point.description,
            'openUntil': point.openUntil,
            'type': point.type,
            'location': point.location,
          },
        ),
      ),
    );

    if (result == null) return;

    final newLocation = result['location'] as LatLng;
    setState(() {
      _nearbyPoints[index] = _DropPoint(
        name: result['name'] as String,
        area: result['area'] as String,
        address: result['address'] as String? ?? '',
        description: result['description'] as String? ?? '',
        openUntil: (result['openUntil'] as String?)?.isNotEmpty == true
            ? result['openUntil'] as String
            : '-',
        type: result['type'] as DropPointType? ?? point.type,
        distance: _formatDistance(newLocation),
        location: newLocation,
      );
      _selectedIndex = index;
    });
    await _savePoints();

    _mapController.move(newLocation, 16);

    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Perubahan disimpan')));
    }
  }

  String _formatDistance(LatLng target) {
    if (_currentPosition == null) return '-';
    final meters = Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      target.latitude,
      target.longitude,
    );
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  void _openDetailPage(int index) {
    final point = _nearbyPoints[index];
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LocationDetailPage(
          name: point.name,
          type: point.type,
          address: point.address.isNotEmpty ? point.address : point.area,
          openUntil: point.openUntil,
          distance: point.distance,
          description: point.description,
        ),
      ),
    );
  }

  void _goToPoint(int index) {
    final point = _nearbyPoints[index];
    setState(() => _selectedIndex = index);
    _mapController.move(point.location, 16);
  }

  Future<void> _confirmDelete(int index) async {
    if (!_canManageLocations) return;

    final point = _nearbyPoints[index];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus titik setoran?'),
        content: Text('"${point.name}" akan dihapus secara permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _nearbyPoints.removeAt(index);
      if (_selectedIndex == index) {
        _selectedIndex = null;
      } else if (_selectedIndex != null && _selectedIndex! > index) {
        _selectedIndex = _selectedIndex! - 1;
      }
    });
    await _savePoints();

    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${point.name} dihapus')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountController = widget.accountController;
    if (accountController == null) return _buildPage(context);
    return ListenableBuilder(
      listenable: accountController,
      builder: (context, _) => _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
    final theme = Theme.of(context);
    final center = _currentPosition ?? const LatLng(-6.2088, 106.8456);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Titik setoran'),
        actions: [
          AccountHeaderButton(onPressed: widget.onOpenProfile),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            _buildMainColumn(theme, center),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) => SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child:
                    _selectedIndex != null &&
                        _selectedIndex! < _nearbyPoints.length
                    ? _buildDetailPanel(theme, _selectedIndex!)
                    : const SizedBox.shrink(key: ValueKey('no-selection')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainColumn(ThemeData theme, LatLng center) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari nama, wilayah, atau alamat',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => _searchController.clear(),
                    ),
              filled: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('Semua'),
                          selected: _typeFilter == null,
                          onSelected: (_) => setState(() => _typeFilter = null),
                        ),
                      ),
                      for (final type in DropPointType.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            avatar: Icon(type.icon, size: 16),
                            label: Text(type.label),
                            selected: _typeFilter == type,
                            onSelected: (_) =>
                                setState(() => _typeFilter = type),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_canManageLocations) ...[
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: _openAddForm,
                    icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                    label: const Text('Tambah lokasi'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 15,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.yourcompany.kelolakita',
                    ),
                    MarkerLayer(
                      markers: [
                        if (_currentPosition != null)
                          Marker(
                            point: _currentPosition!,
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.my_location,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        for (final i in _visibleIndexes)
                          Marker(
                            point: _nearbyPoints[i].location,
                            width: 40,
                            height: 40,
                            child: GestureDetector(
                              onTap: () => _goToPoint(i),
                              child: Icon(
                                _nearbyPoints[i].type.icon,
                                color: _selectedIndex == i
                                    ? theme.colorScheme.primary
                                    : Colors.redAccent,
                                size: 32,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
        Expanded(
          child: Builder(
            builder: (context) {
              final visible = _visibleIndexes;

              if (_nearbyPoints.isEmpty) {
                return Center(
                  child: Text(
                    'Belum ada titik setoran. Tekan tombol di bawah untuk menambahkan.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }

              if (visible.isEmpty) {
                return Center(
                  child: Text(
                    'Tidak ada titik setoran yang cocok.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
                itemCount: visible.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, i) => _buildPointCard(theme, visible[i]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDetailPanel(ThemeData theme, int index) {
    final point = _nearbyPoints[index];

    return Container(
      key: ValueKey('detail-$index'),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      point.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          point.type.icon,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          point.type.label,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _selectedIndex = null),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.place_outlined,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  point.address.isNotEmpty ? point.address : point.area,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text('Buka sampai ${point.openUntil}'),
              const SizedBox(width: 16),
              Icon(
                Icons.near_me_outlined,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(point.distance),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (_canManageLocations)
                Expanded(
                  child: _buildDetailAction(
                    theme: theme,
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    onTap: () => _openEditForm(index),
                  ),
                ),
              Expanded(
                child: _buildDetailAction(
                  theme: theme,
                  icon: Icons.info_outline,
                  label: 'Lihat detail',
                  onTap: () => _openDetailPage(index),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailAction({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final effectiveColor = color ?? theme.colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: effectiveColor.withValues(alpha: 0.12),
              child: Icon(icon, color: effectiveColor),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: effectiveColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPointCard(ThemeData theme, int index) {
    final point = _nearbyPoints[index];
    final selected = _selectedIndex == index;

    return Card(
      color: selected ? theme.colorScheme.primaryContainer : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _goToPoint(index),
        onLongPress: _canManageLocations ? () => _openEditForm(index) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  point.type.icon,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            point.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            point.type.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      point.address.isNotEmpty
                          ? '${point.address} · ${point.distance}'
                          : '${point.area} · ${point.distance}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Buka sampai ${point.openUntil}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_canManageLocations)
                IconButton(
                  onPressed: () => _confirmDelete(index),
                  icon: const Icon(Icons.delete_outline),
                  color: theme.colorScheme.error,
                  tooltip: 'Hapus',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

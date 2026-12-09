import 'package:material_ui/material_ui.dart';

import 'location_form_page.dart';
import '../schedule/schedule_page.dart';

class LocationDetailPage extends StatelessWidget {
  const LocationDetailPage({
    super.key,
    required this.name,
    required this.type,
    required this.address,
    required this.openUntil,
    required this.distance,
    required this.description,
  });

  final String name;
  final DropPointType type;
  final String address;
  final String openUntil;
  final String distance;
  final String description;

  void _openScheduleForm(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SchedulePage()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail lokasi')),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(type.icon, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    type.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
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
                      address,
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
                  Text('Buka sampai $openUntil'),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.near_me_outlined,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(distance),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Deskripsi',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(description, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _openScheduleForm(context),
            icon: const Icon(Icons.event_available_outlined),
            label: const Text('Buat jadwal setoran'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ),
    );
  }
}

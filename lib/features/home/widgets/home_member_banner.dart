import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../account/account_profile.dart';
import '../../education/education_theme.dart';
import '../../education/widgets/education_widgets.dart';
import '../home_assets.dart';
import 'home_shared_widgets.dart';

class HomeMemberBanner extends StatelessWidget {
  const HomeMemberBanner({
    super.key,
    required this.profile,
    required this.onOpenSchedule,
    required this.onOpenProfile,
  });

  final AccountProfile profile;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenProfile;

  static String roleLabel(String role) => switch (role) {
    'manager' => 'Pengelola',
    'partner' => 'Mitra',
    _ => 'Warga',
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badgeText = roleLabel(profile.role);

    final info = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Home3dIcon(
          assetPath: HomeAssets.sparkIcon,
          fallbackIcon: LucideIcons.award,
          size: 48,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  EduStatusBadge(label: badgeText),
                  EduStatusBadge(
                    label: '${profile.points} poin',
                    foreground: EduColors.warning,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                profile.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pantau jadwal setor, ajukan barang, dan lihat progres poin akunmu.',
                style: textTheme.bodySmall?.copyWith(
                  color: EduColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: onOpenSchedule,
          style: eduSecondaryButtonStyle(),
          icon: const Icon(LucideIcons.calendarClock, size: 16),
          label: const Text('Cek jadwal'),
        ),
        FilledButton(
          onPressed: onOpenProfile,
          style: eduPrimaryButtonStyle(),
          child: const Text('Akun saya'),
        ),
      ],
    );

    return HomeCard(
      color: EduColors.surface,
      padding: const EdgeInsets.all(18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 720) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: info),
                const SizedBox(width: 16),
                actions,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              info,
              const SizedBox(height: 14),
              actions,
            ],
          );
        },
      ),
    );
  }
}

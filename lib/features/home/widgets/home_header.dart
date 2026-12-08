import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../account/account_profile.dart';
import '../../education/education_theme.dart';
import '../home_assets.dart';
import 'home_shared_widgets.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.profile,
    required this.onOpenProfile,
  });

  final AccountProfile? profile;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final user = profile;
    final greeting = user == null
        ? 'Kelola barang & sampah terarah'
        : 'Halo, ${user.firstName.trim().isNotEmpty ? user.firstName.trim() : user.username}';
    final pillLabel = user == null ? 'Masuk akun' : '${user.points} poin';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Home3dIcon(
          assetPath: HomeAssets.brandLeafIcon,
          fallbackIcon: LucideIcons.leaf,
          size: 40,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KelolaKita',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: EduColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: EduColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: user == null
              ? 'Masuk akun'
              : 'Profil akun, ${user.points} poin',
          child: Material(
            color: EduColors.surface,
            shape: const StadiumBorder(
              side: BorderSide(color: EduColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpenProfile,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (user != null)
                        const Home3dIcon(
                          assetPath: HomeAssets.sparkIcon,
                          fallbackIcon: LucideIcons.sparkles,
                          size: 20,
                        )
                      else
                        const Icon(
                          LucideIcons.userRound,
                          size: 16,
                          color: EduColors.lime,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        pillLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: EduColors.lime,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

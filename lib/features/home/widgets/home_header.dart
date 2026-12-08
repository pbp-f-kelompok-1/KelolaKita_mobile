import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../account/account_profile.dart';
import '../../education/education_theme.dart';
import '../../education/widgets/education_widgets.dart';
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
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    final accountPill = Semantics(
      button: true,
      label: user == null ? 'Masuk akun' : 'Profil akun, ${user.points} poin',
      child: Material(
        color: EduColors.surface,
        shape: const StadiumBorder(side: BorderSide(color: EduColors.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpenProfile,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                  Flexible(
                    child: Text(
                      pillLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: EduColors.lime,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 340;
        final isDesktop = isEduDesktopWidth(constraints.maxWidth);
        final stackVertically =
            constraints.maxWidth < 260 ||
            (textScale > 1.35 && constraints.maxWidth < 480);

        final brandBlock = Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Home3dIcon(
              assetPath: HomeAssets.brandLeafIcon,
              fallbackIcon: LucideIcons.leaf,
              size: isDesktop
                  ? 44
                  : isCompact
                  ? 34
                  : 40,
            ),
            SizedBox(width: isCompact ? 10 : 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KelolaKita',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isDesktop
                          ? 23
                          : isCompact
                          ? 19
                          : 21,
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
                    style: TextStyle(
                      fontSize: isDesktop ? 13 : 12.5,
                      color: EduColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [brandBlock, const SizedBox(height: 10), accountPill],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: brandBlock),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.46,
              ),
              child: accountPill,
            ),
          ],
        );
      },
    );
  }
}

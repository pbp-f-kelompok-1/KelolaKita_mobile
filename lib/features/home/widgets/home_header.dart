import '../../account/account_header_button.dart';

import 'package:material_ui/material_ui.dart';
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
    final accountPill = AccountHeaderButton(onPressed: onOpenProfile);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 340;
        final isDesktop = isEduDesktopWidth(constraints.maxWidth);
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

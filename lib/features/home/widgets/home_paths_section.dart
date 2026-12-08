import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../education/education_theme.dart';
import '../../education/widgets/education_widgets.dart';
import '../home_models.dart';
import 'home_shared_widgets.dart';

class HomePathsSection extends StatelessWidget {
  const HomePathsSection({
    super.key,
    required this.onSelectPath,
  });

  final ValueChanged<HomePathSpec> onSelectPath;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ALUR PENANGANAN',
          style: textTheme.labelSmall?.copyWith(
            color: EduColors.lime,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Satu barang, tiga kemungkinan baik',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Tentukan jalur penanganan yang sesuai sebelum menjadwalkan penyetoran.',
          style: textTheme.bodyMedium?.copyWith(color: EduColors.muted),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            if (width >= kEduDesktopBreakpoint) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < kHome3rPaths.length; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      Expanded(
                        child: _HomePathCard(
                          path: kHome3rPaths[i],
                          onTap: () => onSelectPath(kHome3rPaths[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }
            if (width >= kEduTabletBreakpoint && kHome3rPaths.length >= 3) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _HomePathCard(
                            path: kHome3rPaths[0],
                            onTap: () => onSelectPath(kHome3rPaths[0]),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _HomePathCard(
                            path: kHome3rPaths[1],
                            onTap: () => onSelectPath(kHome3rPaths[1]),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _HomePathCard(
                    path: kHome3rPaths[2],
                    onTap: () => onSelectPath(kHome3rPaths[2]),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < kHome3rPaths.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _HomePathCard(
                    path: kHome3rPaths[i],
                    onTap: () => onSelectPath(kHome3rPaths[i]),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _HomePathCard extends StatelessWidget {
  const _HomePathCard({
    required this.path,
    required this.onTap,
  });

  final HomePathSpec path;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return HomeCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Home3dIcon(
                      assetPath: path.iconAsset,
                      fallbackIcon: path.fallbackIcon,
                      fallbackColor: path.accent,
                      size: 50,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        path.title,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  path.description,
                  style: textTheme.bodyMedium?.copyWith(
                    color: EduColors.muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < path.bullets.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          LucideIcons.check,
                          size: 15,
                          color: path.accent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          path.bullets[i],
                          style: textTheme.bodySmall?.copyWith(
                            color: EduColors.text,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: path.accent,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              minimumSize: const Size(48, 44),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    path.actionLabel,
                    style: textTheme.labelLarge?.copyWith(
                      color: path.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(LucideIcons.arrowRight, size: 16, color: path.accent),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

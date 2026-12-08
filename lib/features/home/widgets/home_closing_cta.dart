import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../education/education_theme.dart';
import '../../education/widgets/education_widgets.dart';
import 'home_shared_widgets.dart';

class HomeClosingCta extends StatelessWidget {
  const HomeClosingCta({
    super.key,
    required this.onStartSubmission,
    required this.onOpenSchedule,
  });

  final VoidCallback onStartSubmission;
  final VoidCallback onOpenSchedule;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;
        final isCompact = constraints.maxWidth < 360;

        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Siap mengelola barang dengan lebih terarah?',
              style:
                  (isWide ? textTheme.headlineSmall : textTheme.titleLarge)
                      ?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: EduColors.text,
                        height: 1.25,
                      ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajukan barang layak pakai untuk disalurkan atau atur jadwal setor sampah terpilah ke mitra terdekat.',
              style: textTheme.bodyMedium?.copyWith(
                color: EduColors.text.withValues(alpha: 0.86),
                height: 1.45,
              ),
            ),
          ],
        );

        final actions = Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: onStartSubmission,
              style: eduPrimaryButtonStyle(),
              icon: const Icon(LucideIcons.packagePlus, size: 17),
              label: const Text('Ajukan barang'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenSchedule,
              style: eduSecondaryButtonStyle().copyWith(
                backgroundColor: WidgetStatePropertyAll(
                  EduColors.page.withValues(alpha: 0.35),
                ),
              ),
              icon: const Icon(LucideIcons.calendarClock, size: 17),
              label: const Text('Atur jadwal setor'),
            ),
          ],
        );

        return Semantics(
          container: true,
          child: HomeCard(
            color: EduColors.forest,
            padding: EdgeInsets.all(
              isCompact ? 16 : isWide ? 28 : 20,
            ),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: copy),
                      const SizedBox(width: 24),
                      actions,
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      copy,
                      const SizedBox(height: 18),
                      actions,
                    ],
                  ),
          ),
        );
      },
    );
  }
}

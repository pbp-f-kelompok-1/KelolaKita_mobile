import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../education/education_theme.dart';

/// Merender aset ikon 3D Beranda tanpa kotak luar, dengan fallback ikon Lucide.
class Home3dIcon extends StatelessWidget {
  const Home3dIcon({
    super.key,
    required this.assetPath,
    required this.fallbackIcon,
    this.size = 44,
    this.fallbackColor = EduColors.lime,
  });

  final String assetPath;
  final IconData fallbackIcon;
  final double size;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: EduColors.raised,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Icon(fallbackIcon, color: fallbackColor, size: size * 0.5),
      ),
    );
  }
}

class HomeCard extends StatelessWidget {
  const HomeCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color = EduColors.surface,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

class HomeInlineNotice extends StatelessWidget {
  const HomeInlineNotice({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Muat ulang',
    this.icon = LucideIcons.wifiOff,
  });

  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: EduColors.raised,
        borderRadius: BorderRadius.circular(EduRadii.inner),
        border: Border.all(color: EduColors.line),
      ),
      child: Row(
        children: [
          Icon(icon, color: EduColors.warning, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: EduColors.muted,
                height: 1.35,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: EduColors.lime,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                retryLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlaceholderBar extends StatelessWidget {
  const _PlaceholderBar({required this.height, this.width});

  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: EduColors.raised,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class HomeMetricPlaceholder extends StatelessWidget {
  const HomeMetricPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeCard(
      padding: EdgeInsets.all(14),
      child: Row(
        children: [
          _PlaceholderBar(width: 44, height: 44),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PlaceholderBar(width: 64, height: 20),
                SizedBox(height: 8),
                _PlaceholderBar(width: 104, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HomeHighlightPlaceholder extends StatelessWidget {
  const HomeHighlightPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return HomeCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(color: EduColors.raised),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PlaceholderBar(width: 72, height: 18),
                SizedBox(height: 10),
                _PlaceholderBar(height: 16),
                SizedBox(height: 6),
                _PlaceholderBar(width: 140, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

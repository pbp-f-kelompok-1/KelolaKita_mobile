import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

// Ikon modul Edukasi memakai Lucide (https://lucide.dev/icons/, lisensi ISC) dan aset 3D lokal.
import '../education_models.dart';
import '../education_theme.dart';

const String kArticleFallbackAsset =
    'assets/images/education/fallbacks/article-fallback.webp';
const String kAgendaFallbackAsset =
    'assets/images/education/fallbacks/agenda-fallback.webp';
const String kDistributionFallbackAsset =
    'assets/images/education/fallbacks/penyaluran-fallback.webp';

const String kEduNavArtikelIcon =
    'assets/images/education/icons/nav_artikel.png';
const String kEduNavAgendaIcon =
    'assets/images/education/icons/nav_agenda.png';
const String kEduNavPenyaluranIcon =
    'assets/images/education/icons/nav_penyaluran.png';
const String kEduNavMitraIcon =
    'assets/images/education/icons/nav_mitra.png';

Future<PickedEducationImage?> pickEducationImage() async {
  final picker = ImagePicker();
  final file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 1920,
    imageQuality: 88,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty) return null;
  final name = file.name.trim().isEmpty ? 'upload.jpg' : file.name.trim();
  return PickedEducationImage(filename: name, bytes: bytes);
}

const double kEduTabletBreakpoint = 600;
const double kEduDesktopBreakpoint = 1080;
const double kEduUltraWideBreakpoint = 1520;
const double kEduMaxWideWidth = 1680;
const double kEduMaxReadingWidth = 860;

bool isEduTabletWidth(double width) => width >= kEduTabletBreakpoint;

bool isEduDesktopWidth(double width) => width >= kEduDesktopBreakpoint;

int eduResponsiveColumns(
  double contentWidth, {
  int tabletColumns = 2,
  int? desktopColumns,
  int? ultraWideColumns,
  double breakpoint = kEduTabletBreakpoint,
}) {
  if (contentWidth < breakpoint || tabletColumns <= 1) return 1;
  if (ultraWideColumns != null && contentWidth >= kEduUltraWideBreakpoint) {
    return ultraWideColumns;
  }
  if (desktopColumns != null && contentWidth >= kEduDesktopBreakpoint) {
    return desktopColumns;
  }
  return tabletColumns;
}

EdgeInsets eduResponsivePadding(
  double viewportWidth, {
  double top = 16,
  double bottom = 28,
  double maxWidth = kEduMaxWideWidth,
}) {
  final baseSide = viewportWidth < 360
      ? 16.0
      : viewportWidth >= 1440
      ? 44.0
      : isEduDesktopWidth(viewportWidth)
      ? 36.0
      : isEduTabletWidth(viewportWidth)
      ? 28.0
      : 20.0;
  final extra = (viewportWidth - maxWidth) / 2;
  final side = extra > baseSide ? extra : baseSide;
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}

class EduResponsiveGrid extends StatelessWidget {
  const EduResponsiveGrid({
    super.key,
    required this.children,
    this.spacing = 12,
    this.tabletColumns = 2,
    this.desktopColumns,
    this.ultraWideColumns,
    this.breakpoint = kEduTabletBreakpoint,
  });

  final List<Widget> children;
  final double spacing;
  final int tabletColumns;
  final int? desktopColumns;
  final int? ultraWideColumns;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = eduResponsiveColumns(
          constraints.maxWidth,
          tabletColumns: tabletColumns,
          desktopColumns: desktopColumns,
          ultraWideColumns: ultraWideColumns,
          breakpoint: breakpoint,
        );
        if (cols == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: spacing),
                children[i],
              ],
            ],
          );
        }
        final itemWidth =
            (constraints.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children) SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

Widget buildEduResponsiveSliver<T>({
  required List<T> items,
  required double maxWidth,
  required Widget Function(T item) itemBuilder,
  double spacing = 12,
  int tabletColumns = 2,
  int? desktopColumns,
  int? ultraWideColumns,
  double breakpoint = kEduTabletBreakpoint,
}) {
  if (items.isEmpty) {
    return const SliverToBoxAdapter(child: SizedBox.shrink());
  }
  final cols = eduResponsiveColumns(
    maxWidth,
    tabletColumns: tabletColumns,
    desktopColumns: desktopColumns,
    ultraWideColumns: ultraWideColumns,
    breakpoint: breakpoint,
  );
  if (cols == 1) {
    return SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => SizedBox(height: spacing),
      itemBuilder: (_, index) => itemBuilder(items[index]),
    );
  }
  final rowCount = (items.length / cols).ceil();
  return SliverList.separated(
    itemCount: rowCount,
    separatorBuilder: (_, _) => SizedBox(height: spacing),
    itemBuilder: (_, rowIndex) {
      final start = rowIndex * cols;
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int col = 0; col < cols; col++) ...[
              if (col > 0) SizedBox(width: spacing),
              if (start + col < items.length)
                Expanded(child: itemBuilder(items[start + col]))
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ],
        ),
      );
    },
  );
}

const List<String> _idMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _twoDigits(int value) => value.toString().padLeft(2, '0');

String eduMonthShort(DateTime dateTime) =>
    _idMonths[dateTime.toLocal().month - 1];

String formatEduDate(DateTime dateTime) {
  final local = dateTime.toLocal();
  return '${local.day} ${_idMonths[local.month - 1]} ${local.year}';
}

String formatEduTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  return '${_twoDigits(local.hour)}.${_twoDigits(local.minute)}';
}

String formatEduDateTime(DateTime dateTime) =>
    '${formatEduDate(dateTime)}, ${formatEduTime(dateTime)} WIB';

String formatEduTimeRange(DateTime start, [DateTime? end]) {
  final startLabel = formatEduTime(start);
  if (end == null) return '$startLabel WIB';
  return '$startLabel–${formatEduTime(end)} WIB';
}

ButtonStyle eduPrimaryButtonStyle() => FilledButton.styleFrom(
  backgroundColor: EduColors.primaryButton,
  foregroundColor: EduColors.onAccent,
  minimumSize: const Size(48, 48),
  shape: const StadiumBorder(),
  textStyle: const TextStyle(fontWeight: FontWeight.w700),
);

ButtonStyle eduSecondaryButtonStyle() => OutlinedButton.styleFrom(
  foregroundColor: EduColors.text,
  side: const BorderSide(color: EduColors.line),
  minimumSize: const Size(48, 48),
  shape: const StadiumBorder(),
  textStyle: const TextStyle(fontWeight: FontWeight.w600),
);

Widget buildEduLoadMoreButton({
  required bool loadingMore,
  required VoidCallback onPressed,
  bool wide = false,
}) {
  final button = OutlinedButton(
    onPressed: loadingMore ? null : onPressed,
    style: eduSecondaryButtonStyle(),
    child: loadingMore
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: EduColors.primaryButton,
            ),
          )
        : const Text('Muat lebih banyak'),
  );
  if (!wide) return button;
  return Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: SizedBox(width: double.infinity, child: button),
    ),
  );
}

AppBar eduAppBar(
  String title, {
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) => AppBar(
  title: Text(title),
  centerTitle: false,
  titleSpacing: 4,
  backgroundColor: EduColors.page,
  foregroundColor: EduColors.text,
  surfaceTintColor: Colors.transparent,
  scrolledUnderElevation: 0,
  elevation: 0,
  titleTextStyle: const TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 19,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: EduColors.text,
  ),
  iconTheme: const IconThemeData(color: EduColors.text, size: 22),
  actions: actions,
  bottom:
      bottom ??
      PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: EduColors.line.withValues(alpha: 0.45),
        ),
      ),
);

InputDecoration eduInputDecoration(String label, {String? hint}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: EduColors.surface,
      labelStyle: const TextStyle(
        color: EduColors.muted,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: const TextStyle(
        color: EduColors.control,
        fontWeight: FontWeight.w400,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(EduRadii.inner),
        borderSide: const BorderSide(color: EduColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(EduRadii.inner),
        borderSide: const BorderSide(color: EduColors.lime, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(EduRadii.inner),
        borderSide: const BorderSide(color: EduColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(EduRadii.inner),
        borderSide: const BorderSide(color: EduColors.danger, width: 1.5),
      ),
    );

class EduSectionHeader extends StatelessWidget {
  const EduSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final titleColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: EduColors.text,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: EduColors.muted,
            ),
          ),
        ],
      ],
    );

    if (actionLabel == null || onAction == null) return titleColumn;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackVertically =
            constraints.maxWidth < 260 ||
            (textScale > 1.35 && constraints.maxWidth < 480);
        final actionButton = TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: EduColors.lime,
            minimumSize: const Size(48, 48),
            padding: EdgeInsets.symmetric(
              horizontal: stackVertically ? 4 : 12,
            ),
          ),
          child: Text(
            actionLabel!,
            maxLines: stackVertically ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );

        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleColumn,
              const SizedBox(height: 4),
              actionButton,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: titleColumn),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.5),
              child: actionButton,
            ),
          ],
        );
      },
    );
  }
}

class EduStatusBadge extends StatelessWidget {
  const EduStatusBadge({
    super.key,
    required this.label,
    this.foreground = EduColors.lime,
    this.background,
  });

  final String label;
  final Color foreground;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? foreground.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(EduRadii.pill),
        border: Border.all(color: foreground.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class EduStatCard extends StatelessWidget {
  const EduStatCard({
    super.key,
    required this.value,
    required this.label,
    this.onTap,
    this.compact = false,
  });

  final String value;
  final String label;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: EduColors.lime,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: EduColors.muted,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData eduDistributionIcon(String itemName) {
  final lower = itemName.toLowerCase();
  if (lower.contains('pakaian') ||
      lower.contains('baju') ||
      lower.contains('kemeja') ||
      lower.contains('jaket')) {
    return LucideIcons.shirt;
  }
  if (lower.contains('buku') ||
      lower.contains('bacaan') ||
      lower.contains('pelajaran')) {
    return LucideIcons.bookOpen;
  }
  if (lower.contains('mainan') || lower.contains('edukatif')) {
    return LucideIcons.puzzle;
  }
  if (lower.contains('alat tulis') || lower.contains('belajar')) {
    return LucideIcons.pencilRuler;
  }
  if (lower.contains('sekolah')) return LucideIcons.backpack;
  if (lower.contains('tas') || lower.contains('tote')) {
    return LucideIcons.shoppingBag;
  }
  if (lower.contains('sepatu') || lower.contains('sandal')) {
    return LucideIcons.footprints;
  }
  if (lower.contains('rumah tangga') ||
      lower.contains('perabot') ||
      lower.contains('meja') ||
      lower.contains('kursi')) {
    return LucideIcons.armchair;
  }
  if (lower.contains('kebersihan')) return LucideIcons.sprayCan;
  return LucideIcons.packageCheck;
}

IconData eduPartnerIcon(String category, String name) {
  if (category == 'panti_asuhan') return LucideIcons.houseHeart;
  final lower = name.toLowerCase();
  if (lower.contains('bank sampah') ||
      lower.contains('daur ulang') ||
      lower.contains('recycle')) {
    return LucideIcons.recycle;
  }
  if (lower.contains('bumi') ||
      lower.contains('hutan') ||
      lower.contains('taman')) {
    return LucideIcons.trees;
  }
  if (lower.contains('hijau') ||
      lower.contains('aksi') ||
      lower.contains('lingkungan')) {
    return LucideIcons.sprout;
  }
  return LucideIcons.usersRound;
}

Color eduPartnerAccent(String category) =>
    category == 'panti_asuhan' ? EduColors.warning : EduColors.lime;

String eduDistributionIconAsset(String itemName) {
  final lower = itemName.toLowerCase();
  if (lower.contains('pakaian') ||
      lower.contains('baju') ||
      lower.contains('kemeja') ||
      lower.contains('jaket') ||
      lower.contains('sepatu') ||
      lower.contains('sandal') ||
      lower.contains('seragam')) {
    return 'assets/images/education/icons/dist_pakaian.png';
  }
  if (lower.contains('buku') ||
      lower.contains('bacaan') ||
      lower.contains('pelajaran') ||
      lower.contains('alat tulis') ||
      lower.contains('belajar') ||
      lower.contains('sekolah')) {
    return 'assets/images/education/icons/dist_buku.png';
  }
  if (lower.contains('mainan') || lower.contains('edukatif')) {
    return 'assets/images/education/icons/dist_mainan.png';
  }
  if (lower.contains('rumah tangga') ||
      lower.contains('perabot') ||
      lower.contains('meja') ||
      lower.contains('kursi') ||
      lower.contains('kebersihan')) {
    return 'assets/images/education/icons/dist_rumah.png';
  }
  return 'assets/images/education/icons/dist_paket.png';
}

String eduPartnerIconAsset(String category, String name) {
  if (category == 'panti_asuhan') {
    return 'assets/images/education/icons/partner_panti.png';
  }
  final lower = name.toLowerCase();
  if (lower.contains('bank sampah') ||
      lower.contains('daur ulang') ||
      lower.contains('recycle') ||
      lower.contains('pilah')) {
    return 'assets/images/education/icons/partner_bank_sampah.png';
  }
  if (lower.contains('hijau') ||
      lower.contains('aksi') ||
      lower.contains('lingkungan') ||
      lower.contains('bumi') ||
      lower.contains('hutan') ||
      lower.contains('taman') ||
      lower.contains('asri') ||
      lower.contains('lestari') ||
      lower.contains('kebun')) {
    return 'assets/images/education/icons/partner_hijau.png';
  }
  return 'assets/images/education/icons/partner_komunitas.png';
}

class Edu3dIconBox extends StatelessWidget {
  const Edu3dIconBox({
    super.key,
    required this.assetPath,
    required this.fallbackIcon,
    this.size = 50,
    this.accent = EduColors.lime,
    this.background = EduColors.raised,
  });

  final String assetPath;
  final IconData fallbackIcon;
  final double size;
  final Color accent;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(background, EduColors.forest, 0.45)!,
            background,
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      alignment: Alignment.center,
      child: Image.asset(
        assetPath,
        width: size - 10,
        height: size - 10,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(fallbackIcon, color: accent, size: 20),
      ),
    );
  }
}

class EduIconBox extends StatelessWidget {
  const EduIconBox({
    super.key,
    required this.icon,
    this.size = 48,
    this.color = EduColors.lime,
    this.background = EduColors.raised,
  });

  final IconData icon;
  final double size;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(background, EduColors.forest, 0.45)!,
            background,
          ],
        ),
        borderRadius: BorderRadius.circular(EduRadii.inner),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: 20),
    );
  }
}

class EduEmptyState extends StatelessWidget {
  const EduEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            EduIconBox(icon: icon, size: 52),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: EduColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: EduColors.muted,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onAction,
                style: eduSecondaryButtonStyle(),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EduErrorState extends StatelessWidget {
  const EduErrorState({
    super.key,
    this.message = 'Konten belum bisa dimuat.',
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const EduIconBox(
              icon: LucideIcons.wifiOff,
              color: EduColors.danger,
              background: EduColors.dangerSoft,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: EduColors.text),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onRetry,
              style: eduPrimaryButtonStyle(),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class EduNetworkImage extends StatefulWidget {
  const EduNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackIcon = LucideIcons.bookOpen,
    this.fallbackAsset,
    this.maxRetries = 2,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData fallbackIcon;
  final String? fallbackAsset;
  final int maxRetries;

  @override
  State<EduNetworkImage> createState() => _EduNetworkImageState();
}

class _EduNetworkImageState extends State<EduNetworkImage> {
  int _attempt = 0;
  Timer? _retryTimer;

  @override
  void didUpdateWidget(covariant EduNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _attempt = 0;
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  void _scheduleRetry() {
    if (_attempt >= widget.maxRetries || (_retryTimer?.isActive ?? false)) {
      return;
    }
    final delay = Duration(milliseconds: _attempt == 0 ? 400 : 1200);
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (!mounted) return;
      NetworkImage(widget.url).evict();
      setState(() => _attempt++);
    });
  }

  Widget _buildFallback() {
    final iconFallback = Container(
      width: widget.width,
      height: widget.height,
      color: EduColors.forest,
      alignment: Alignment.center,
      child: Icon(widget.fallbackIcon, color: EduColors.lime, size: 36),
    );
    if (widget.fallbackAsset == null) return iconFallback;
    return Image.asset(
      widget.fallbackAsset!,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      errorBuilder: (_, _, _) => iconFallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.url.trim().isEmpty) return _buildFallback();
    return Image.network(
      widget.url,
      key: ValueKey('${widget.url}#$_attempt'),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
      errorBuilder: (_, _, _) {
        _scheduleRetry();
        return _buildFallback();
      },
    );
  }
}

class EduImageUploadCard extends StatelessWidget {
  const EduImageUploadCard({
    super.key,
    required this.title,
    required this.helperText,
    required this.fallbackAsset,
    required this.onPick,
    this.existingImageUrl = '',
    this.pickedImage,
    this.onClear,
    this.enabled = true,
  });

  final String title;
  final String helperText;
  final String fallbackAsset;
  final String existingImageUrl;
  final PickedEducationImage? pickedImage;
  final VoidCallback onPick;
  final VoidCallback? onClear;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final hasPicked = pickedImage != null;
    final hasUploaded = existingImageUrl.contains('/media/');
    final badgeLabel = hasPicked
        ? 'Foto baru'
        : hasUploaded
        ? 'Terunggah'
        : 'Bawaan';
    final badgeColor = hasPicked
        ? EduColors.lime
        : hasUploaded
        ? EduColors.success
        : EduColors.muted;

    return Card(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.inner),
        side: const BorderSide(color: EduColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: EduColors.text,
                    ),
                  ),
                ),
                EduStatusBadge(label: badgeLabel, foreground: badgeColor),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: enabled ? onPick : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 76,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: EduColors.raised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: hasPicked ? EduColors.lime : EduColors.line,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            hasPicked
                                ? LucideIcons.imagePlus
                                : LucideIcons.camera,
                            color: EduColors.lime,
                            size: 20,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            hasPicked ? 'Ganti foto' : 'Unggah foto',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: EduColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 104,
                    height: 76,
                    color: EduColors.forest,
                    child: hasPicked
                        ? Image.memory(
                            pickedImage!.bytes,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Image.asset(
                              fallbackAsset,
                              fit: BoxFit.cover,
                            ),
                          )
                        : EduNetworkImage(
                            url: existingImageUrl,
                            fallbackAsset: fallbackAsset,
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              helperText,
              style: const TextStyle(
                fontSize: 12,
                color: EduColors.muted,
                height: 1.35,
              ),
            ),
            if (hasPicked && onClear != null) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: enabled ? onClear : null,
                style: TextButton.styleFrom(
                  foregroundColor: EduColors.muted,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 36),
                ),
                icon: const Icon(LucideIcons.rotateCcw, size: 15),
                label: const Text(
                  'Gunakan gambar bawaan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EduLocationMapPreview extends StatefulWidget {
  const EduLocationMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height = 168,
    this.initialZoom = 15,
    this.tileProvider,
  });

  final double? latitude;
  final double? longitude;
  final double height;
  final double initialZoom;
  final TileProvider? tileProvider;

  @override
  State<EduLocationMapPreview> createState() => _EduLocationMapPreviewState();
}

class _EduLocationMapPreviewState extends State<EduLocationMapPreview> {
  final MapController _mapController = MapController();
  bool _mapReady = false;

  LatLng? get _point =>
      isValidEduCoordinates(widget.latitude, widget.longitude)
      ? LatLng(widget.latitude!, widget.longitude!)
      : null;

  @override
  void didUpdateWidget(covariant EduLocationMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextPoint = _point;
    if (nextPoint == null) {
      _mapReady = false;
      return;
    }
    if ((oldWidget.latitude != widget.latitude ||
            oldWidget.longitude != widget.longitude) &&
        _mapReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_mapReady) return;
        _mapController.move(nextPoint, widget.initialZoom);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _stepZoom(double delta) {
    if (!_mapReady) return;
    final cam = _mapController.camera;
    final target = (cam.zoom + delta).clamp(3.0, 18.0);
    _mapController.move(cam.center, target);
  }

  void _recenter() {
    final point = _point;
    if (!_mapReady || point == null) return;
    _mapController.move(point, widget.initialZoom);
  }

  Widget _mapControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 17, color: EduColors.text),
      style: IconButton.styleFrom(
        backgroundColor: EduColors.page.withValues(alpha: 0.84),
        foregroundColor: EduColors.text,
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        side: const BorderSide(color: EduColors.line),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final point = _point;
    if (point == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: EduColors.raised,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(LucideIcons.mapPinOff, color: EduColors.muted, size: 18),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Koordinat peta belum tersedia untuk lokasi ini.',
                style: TextStyle(fontSize: 12, color: EduColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: point,
                initialZoom: widget.initialZoom,
                minZoom: 3,
                maxZoom: 18,
                onMapReady: () {
                  _mapReady = true;
                  final target = _point;
                  if (target != null) {
                    _mapController.move(target, widget.initialZoom);
                  }
                },
                interactionOptions: const InteractionOptions(
                  flags:
                      InteractiveFlag.pinchZoom |
                      InteractiveFlag.drag |
                      InteractiveFlag.doubleTapZoom,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.yourcompany.kelolakita',
                  tileProvider: widget.tileProvider,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: EduColors.forest,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: EduColors.primaryButton,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.location_on,
                          color: EduColors.primaryButton,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: EduColors.page.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(EduRadii.pill),
                  border: Border.all(
                    color: EduColors.line.withValues(alpha: 0.7),
                  ),
                ),
                child: const Text(
                  '© OpenStreetMap',
                  style: TextStyle(fontSize: 10, color: EduColors.muted),
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _mapControlButton(
                    icon: LucideIcons.minus,
                    tooltip: 'Perkecil peta',
                    onPressed: () => _stepZoom(-1),
                  ),
                  const SizedBox(width: 6),
                  _mapControlButton(
                    icon: LucideIcons.plus,
                    tooltip: 'Perbesar peta',
                    onPressed: () => _stepZoom(1),
                  ),
                  const SizedBox(width: 6),
                  _mapControlButton(
                    icon: LucideIcons.locateFixed,
                    tooltip: 'Pusatkan peta',
                    onPressed: _recenter,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

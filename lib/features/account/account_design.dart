import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

const accountForest = Color(0xFF183C2A);
const accountLine = Color(0xFF425348);
const accountSage = Color(0xFFACD5A5);
const accountWarning = Color(0xFFF2D38B);

void showAccountSuccess(BuildContext context, String message) {
  final theme = Theme.of(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      content: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondaryContainer,
            border: Border.all(color: accountLine),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(LucideIcons.circleCheck, size: 20, color: accountSage),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class AccountLayout extends StatelessWidget {
  const AccountLayout({super.key, required this.children, this.form = false});
  final List<Widget> children;
  final bool form;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: form ? 480 : 620),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

class AccountHeading extends StatelessWidget {
  const AccountHeading(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

class AccountSurface extends StatelessWidget {
  const AccountSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).cardTheme.color,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: accountLine.withValues(alpha: .6)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class ForestHero extends StatelessWidget {
  const ForestHero({super.key, required this.child, this.compact = false});
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accountSage.withValues(alpha: .28)),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [Color(0xFF12251B), accountForest, Color(0xFF345340)],
                ),
              ),
            ),
          ),
          Positioned(
            right: -20,
            top: -30,
            child: ExcludeSemantics(
              child: CustomPaint(
                size: Size(compact ? 156 : 216, compact ? 180 : 244),
                painter: const _Botanical(),
              ),
            ),
          ),
          Padding(padding: EdgeInsets.all(compact ? 20 : 24), child: child),
        ],
      ),
    ),
  );
}

class ForestGlass extends StatelessWidget {
  const ForestGlass({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final solid = MediaQuery.highContrastOf(context);
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? const Color(0xFF26362B) : const Color(0x4D9CC394),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: solid ? accountSage : accountSage.withValues(alpha: .35),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: child,
      ),
    );
    return solid
        ? panel
        : ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: panel,
            ),
          );
  }
}

class _Botanical extends CustomPainter {
  const _Botanical();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 216, size.height / 244);
    final stem = Path()
      ..moveTo(114, 244)
      ..cubicTo(104, 168, 143, 92, 190, 30);
    final line = Paint()
      ..color = const Color(0x667EAE7C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawPath(stem, line);
    for (final (x, y, length, angle) in const [
      (112.0, 214.0, 67.0, -2.34),
      (115.0, 192.0, 81.0, -.56),
      (119.0, 171.0, 66.0, -2.28),
      (126.0, 147.0, 67.0, -.52),
      (135.0, 127.0, 60.0, -2.17),
      (146.0, 103.0, 61.0, -.62),
      (158.0, 83.0, 52.0, -2.0),
      (170.0, 63.0, 42.0, -.69),
      (181.0, 47.0, 34.0, -1.29),
    ]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final blade = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(length * .50, -length * .32, length, 0)
        ..quadraticBezierTo(length * .59, length * .22, 0, 0);
      canvas.drawPath(
        blade,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x1E5B9968), Color(0x507EAE7C)],
          ).createShader(Rect.fromLTWH(0, -length / 3, length, length / 2)),
      );
      canvas.drawPath(blade, line);
      canvas.drawLine(Offset.zero, Offset(length * .92, 0), line);
      canvas.restore();
    }
    final orb = Paint()
      ..color = const Color(0x327EAE7C)
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      const Rect.fromLTWH(65, 22, 185, 185),
      0,
      2 * math.pi,
      false,
      orb,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Botanical oldDelegate) => false;
}

class AccountAction extends StatelessWidget {
  const AccountAction(
    this.label, {
    super.key,
    this.icon,
    this.onPressed,
    this.secondary = false,
    this.pending = false,
    this.destructive = false,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool pending;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final spinning = pending && !MediaQuery.disableAnimationsOf(context);
    final style = ButtonStyle(
      backgroundColor: destructive
          ? WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.disabled) ? null : colors.error,
            )
          : null,
      foregroundColor: pending
          ? WidgetStatePropertyAll(colors.onSurfaceVariant)
          : destructive
          ? WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.disabled) ? null : colors.onError,
            )
          : null,
      minimumSize: const WidgetStatePropertyAll(Size(0, 50)),
      visualDensity: VisualDensity.standard,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
    final Widget leading = spinning
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon, size: 18);
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (spinning || (!pending && icon != null)) ...[
          leading,
          const SizedBox(width: 10),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return secondary
        ? OutlinedButton(
            style: style,
            onPressed: pending ? null : onPressed,
            child: child,
          )
        : FilledButton(
            style: style,
            onPressed: pending ? null : onPressed,
            child: child,
          );
  }
}

class AccountNotice extends StatelessWidget {
  const AccountNotice(
    this.text, {
    super.key,
    this.icon = LucideIcons.circleAlert,
  });
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accountWarning.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accountWarning.withValues(alpha: .32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accountWarning),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}

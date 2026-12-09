import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../education/education_theme.dart';

/// Komponen "Mobile2" dari Figma KelolaKita (halaman Flutter Mobile) yang
/// dipakai modul Penyetoran & Penjemputan. Token warnanya sama dengan
/// [EduColors] (Shared Forest system), jadi dipakai ulang di sini.
abstract final class ScheduleText {
  static const _family = 'Plus Jakarta Sans';

  static const title = TextStyle(
    fontFamily: _family,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    color: EduColors.text,
  );
  static const metric = TextStyle(
    fontFamily: _family,
    fontSize: 40,
    height: 46 / 40,
    fontWeight: FontWeight.w600,
    color: EduColors.lime,
  );
  static const h2 = TextStyle(
    fontFamily: _family,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.06,
    color: EduColors.text,
  );
  static const h3 = TextStyle(
    fontFamily: _family,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
    color: EduColors.text,
  );
  static const h4 = TextStyle(
    fontFamily: _family,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w600,
    color: EduColors.text,
  );
  static const bodyL = TextStyle(
    fontFamily: _family,
    fontSize: 16,
    height: 26 / 16,
    fontWeight: FontWeight.w400,
    color: EduColors.muted,
  );
  static const bodyM = TextStyle(
    fontFamily: _family,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
    color: EduColors.muted,
  );
  static const labelM = TextStyle(
    fontFamily: _family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: EduColors.text,
  );
  static const labelS = TextStyle(
    fontFamily: _family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    color: EduColors.text,
  );
  static const caption = TextStyle(
    fontFamily: _family,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    color: EduColors.muted,
  );
}

/// Ikon SVG `Mobile2/Icons/*` yang diunduh dari Figma.
enum ScheduleIcons {
  arrowLeft('arrow_left'),
  book('book'),
  calendar('calendar'),
  check('check'),
  chevronDown('chevron_down'),
  chevronRight('chevron_right'),
  mapPin('map_pin'),
  user('user');

  const ScheduleIcons(this.file);
  final String file;

  String get asset => 'assets/icons/schedule/$file.svg';
}

class ScheduleIcon extends StatelessWidget {
  const ScheduleIcon(this.icon, {super.key, this.size = 24});

  final ScheduleIcons icon;
  final double size;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset(icon.asset, width: size, height: size);
}

/// `Mobile2/AppBar`: tombol kembali (opsional), judul, subjudul, tombol profil (opsional).
class ScheduleAppBar extends StatelessWidget {
  const ScheduleAppBar({
    super.key,
    required this.title,
    required this.subtitle,
    this.onBack,
    this.onProfile,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) => Container(
    height: 76,
    color: EduColors.page,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(
      children: [
        if (onBack != null) ...[
          _RoundIconButton(
            icon: ScheduleIcons.arrowLeft,
            background: EduColors.surface,
            tooltip: 'Kembali',
            onTap: onBack!,
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: ScheduleText.h3,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: ScheduleText.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (onProfile != null) ...[
          const SizedBox(width: 12),
          _RoundIconButton(
            icon: ScheduleIcons.user,
            background: EduColors.raised,
            tooltip: 'Profil',
            onTap: onProfile!,
          ),
        ],
      ],
    ),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.background,
    required this.tooltip,
    required this.onTap,
  });

  final ScheduleIcons icon;
  final Color background;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: background,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: Center(child: ScheduleIcon(icon)),
        ),
      ),
    ),
  );
}

/// Kolom konten yang bisa digulir dengan padding `Content / scroll`.
class ScheduleScrollBody extends StatelessWidget {
  const ScheduleScrollBody({super.key, required this.children, this.onRefresh});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (_, index) => children[index],
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(
      color: EduColors.lime,
      backgroundColor: EduColors.surface,
      onRefresh: onRefresh!,
      child: list,
    );
  }
}

/// Judul seksi setinggi 44 px (mis. "Aktivitas lainnya").
class ScheduleSectionHeader extends StatelessWidget {
  const ScheduleSectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Semantics(header: true, child: Text(text, style: ScheduleText.h4)),
    ),
  );
}

/// Kartu hijau hutan untuk informasi utama (jadwal berikutnya, tanggal).
class ScheduleForestCard extends StatelessWidget {
  const ScheduleForestCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: EduColors.forest,
      borderRadius: BorderRadius.circular(EduRadii.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          children[i],
        ],
      ],
    ),
  );
}

enum BadgeTone { pending, success, danger, neutral }

/// `Mobile2/Badge`.
class ScheduleBadge extends StatelessWidget {
  const ScheduleBadge(this.label, {super.key, this.tone = BadgeTone.success});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      BadgeTone.pending => (EduColors.raised, EduColors.warning),
      BadgeTone.success => (EduColors.raised, EduColors.success),
      BadgeTone.danger => (EduColors.dangerSoft, EduColors.danger),
      BadgeTone.neutral => (EduColors.raised, EduColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(EduRadii.pill),
      ),
      child: Text(
        label,
        style: ScheduleText.labelS.copyWith(color: foreground),
      ),
    );
  }
}

enum ListRowTrailing { none, chevron, check }

/// `Mobile2/ListRow`: ikon dalam well, judul, keterangan, status, aksi.
class ScheduleListRow extends StatelessWidget {
  const ScheduleListRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.status,
    this.statusColor = EduColors.success,
    this.trailing = ListRowTrailing.none,
    this.selected = false,
    this.imageUrl,
    this.onTap,
  });

  final ScheduleIcons icon;

  /// Foto kecil pengganti [icon]; ikon tetap tampil saat foto belum ada,
  /// sedang dimuat, atau gagal dimuat.
  final String? imageUrl;
  final String title;
  final String subtitle;
  final String? status;
  final Color statusColor;
  final ListRowTrailing trailing;

  /// Menandai baris terpilih (garis tepi lime) untuk daftar yang bisa dipilih.
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: trailing == ListRowTrailing.check ? selected : null,
    child: Material(
      color: EduColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: selected
            ? const BorderSide(color: EduColors.lime)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _RowThumbnail(icon: icon, imageUrl: imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ScheduleText.h4),
                    const SizedBox(height: 4),
                    Text(subtitle, style: ScheduleText.caption),
                    if (status != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        status!,
                        style: ScheduleText.labelS.copyWith(color: statusColor),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing == ListRowTrailing.chevron) ...[
                const SizedBox(width: 12),
                const ScheduleIcon(ScheduleIcons.chevronRight, size: 18),
              ],
              if (trailing == ListRowTrailing.check) ...[
                const SizedBox(width: 12),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: selected ? 1 : 0,
                  child: const ScheduleIcon(ScheduleIcons.check),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Kotak 52×60 di kiri [ScheduleListRow]: foto bila ada, selain itu ikon.
class _RowThumbnail extends StatelessWidget {
  const _RowThumbnail({required this.icon, this.imageUrl});

  final ScheduleIcons icon;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(child: ScheduleIcon(icon));
    final url = imageUrl;
    return Container(
      width: 52,
      height: 60,
      decoration: BoxDecoration(
        color: EduColors.raised,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? fallback
          : ExcludeSemantics(
              child: Image.network(
                url,
                key: ValueKey(url),
                width: 52,
                height: 60,
                fit: BoxFit.cover,
                // `<img>` di web: tidak kena CORS seperti fetch ke host lain.
                webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : fallback,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
    );
  }
}

enum ButtonIntent { primary, secondary, danger }

/// `Mobile2/Button` dengan state Default, Pressed, Disabled, dan Loading.
class ScheduleButton extends StatefulWidget {
  const ScheduleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.intent = ButtonIntent.primary,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonIntent intent;
  final bool loading;

  @override
  State<ScheduleButton> createState() => _ScheduleButtonState();
}

class _ScheduleButtonState extends State<ScheduleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null && !widget.loading;
    final interactive = widget.onPressed != null && !widget.loading;
    final (background, foreground, border) = switch (widget.intent) {
      _ when disabled && widget.intent != ButtonIntent.secondary => (
        EduColors.raised,
        EduColors.muted,
        null,
      ),
      ButtonIntent.primary => (
        EduColors.primaryButton,
        EduColors.onAccent,
        null,
      ),
      ButtonIntent.secondary => (
        EduColors.raised,
        disabled ? EduColors.muted : EduColors.text,
        EduColors.line,
      ),
      ButtonIntent.danger => (EduColors.dangerSoft, EduColors.danger, null),
    };
    final spinner = widget.intent == ButtonIntent.primary
        ? 'assets/icons/schedule/spinner_on_lime.svg'
        : 'assets/icons/schedule/spinner.svg';

    return Semantics(
      button: true,
      enabled: interactive,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: interactive ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: interactive
            ? () {
                HapticFeedback.selectionClick();
                widget.onPressed!();
              }
            : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 90),
          opacity: _pressed ? 0.82 : 1,
          child: Container(
            height: 52,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(EduRadii.pill),
              border: border == null ? null : Border.all(color: border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.loading) ...[
                  _Spinner(asset: spinner),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    style: ScheduleText.labelM.copyWith(color: foreground),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Spinner extends StatefulWidget {
  const _Spinner({required this.asset});

  final String asset;

  @override
  State<_Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<_Spinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _controller,
    child: SvgPicture.asset(widget.asset, width: 20, height: 20),
  );
}

enum _StepState { done, active, upcoming }

/// Indikator tahap pada alur buat/ubah jadwal.
///
/// Tiap langkah berupa bar dengan nomor dan nama. Bar langkah aktif terisi
/// lewat animasi saat layar dibuka, jadi perpindahan tahap terasa seperti
/// slider yang bergeser maju.
class ScheduleStepIndicator extends StatelessWidget {
  const ScheduleStepIndicator({
    super.key,
    required this.steps,
    required this.current,
  });

  final List<String> steps;

  /// Indeks langkah aktif, mulai dari 0.
  final int current;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Langkah ${current + 1} dari ${steps.length}: ${steps[current]}',
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < steps.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              Expanded(
                child: _StepSegment(
                  number: index + 1,
                  label: steps[index],
                  state: index < current
                      ? _StepState.done
                      : index == current
                      ? _StepState.active
                      : _StepState.upcoming,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _StepSegment extends StatelessWidget {
  const _StepSegment({
    required this.number,
    required this.label,
    required this.state,
  });

  final int number;
  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final fill = state == _StepState.upcoming ? 0.0 : 1.0;
    final accent = switch (state) {
      _StepState.done => EduColors.success,
      _StepState.active => EduColors.lime,
      _StepState.upcoming => EduColors.raised,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(EduRadii.pill),
          child: Container(
            height: 6,
            color: EduColors.raised,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              // Hanya langkah aktif yang bergeser dari kosong ke penuh.
              tween: Tween(
                begin: state == _StepState.active ? 0 : fill,
                end: fill,
              ),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => FractionallySizedBox(
                widthFactor: value,
                heightFactor: 1,
                child: ColoredBox(color: accent),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
              child: state == _StepState.done
                  ? const Icon(Icons.check, size: 13, color: EduColors.onAccent)
                  : Text(
                      '$number',
                      style: ScheduleText.caption.copyWith(
                        fontSize: 11,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: state == _StepState.active
                            ? EduColors.onAccent
                            : EduColors.muted,
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: state == _StepState.active
                    ? ScheduleText.labelM
                    : ScheduleText.caption,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Area aksi utama yang menempel di bawah layar form/detail.
class ScheduleStickyAction extends StatelessWidget {
  const ScheduleStickyAction({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    color: EduColors.page,
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
    child: child,
  );
}

/// Label + error bersama untuk `Mobile2/Field` dan `Mobile2/Textarea`.
class _FieldFrame extends StatelessWidget {
  const _FieldFrame({
    required this.label,
    required this.error,
    required this.child,
  });

  final String label;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: ScheduleText.labelM.copyWith(
          color: error == null ? EduColors.text : EduColors.danger,
        ),
      ),
      const SizedBox(height: 8),
      child,
      if (error != null) ...[
        const SizedBox(height: 8),
        Text(
          error!,
          style: ScheduleText.caption.copyWith(color: EduColors.danger),
        ),
      ],
    ],
  );
}

BoxDecoration _controlDecoration({required bool error}) => BoxDecoration(
  color: EduColors.surface,
  borderRadius: BorderRadius.circular(EduRadii.inner),
  border: Border.all(color: error ? EduColors.danger : EduColors.control),
);

/// `Mobile2/Field` sebagai pemilih (select): menampilkan nilai, membuka lembar pilihan.
class ScheduleSelectField extends StatelessWidget {
  const ScheduleSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.error,
    this.showChevron = true,
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback? onTap;
  final String? error;
  final bool showChevron;

  @override
  Widget build(BuildContext context) => _FieldFrame(
    label: label,
    error: error,
    child: Semantics(
      button: true,
      label: label,
      value: value ?? placeholder,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(EduRadii.inner),
          child: Ink(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: _controlDecoration(error: error != null),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScheduleText.bodyM.copyWith(
                      color: value == null ? EduColors.muted : EduColors.text,
                    ),
                  ),
                ),
                if (showChevron) ...[
                  const SizedBox(width: 8),
                  const ScheduleIcon(ScheduleIcons.chevronDown),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// `Mobile2/Field` (satu baris) atau `Mobile2/Textarea` (`multiline: true`) yang bisa diketik.
class ScheduleTextField extends StatelessWidget {
  const ScheduleTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    this.error,
    this.multiline = false,
    this.keyboardType,
    this.maxLength,
    this.textInputAction,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final String? error;
  final bool multiline;
  final TextInputType? keyboardType;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => _FieldFrame(
    label: label,
    error: error,
    child: Container(
      height: multiline ? 112 : 52,
      decoration: _controlDecoration(error: error != null),
      alignment: multiline ? Alignment.topLeft : Alignment.centerLeft,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: multiline ? TextInputType.multiline : keyboardType,
        textInputAction: textInputAction,
        maxLines: multiline ? null : 1,
        expands: multiline,
        maxLength: maxLength,
        cursorColor: EduColors.lime,
        style: ScheduleText.bodyM.copyWith(color: EduColors.text),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          counterText: '',
          hintText: hint,
          hintStyle: ScheduleText.bodyM,
          contentPadding: const EdgeInsets.all(16),
          semanticCounterText: '',
        ),
      ),
    ),
  );
}

/// Opsi pada lembar pilihan [showScheduleOptionSheet].
class ScheduleSheetOption<T> {
  const ScheduleSheetOption({
    required this.value,
    required this.title,
    this.subtitle,
    this.enabled = true,
  });

  final T value;
  final String title;
  final String? subtitle;
  final bool enabled;
}

/// Lembar bawah untuk memilih satu nilai, sebagai pengganti dropdown native.
Future<T?> showScheduleOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<ScheduleSheetOption<T>> options,
  T? selected,
}) => showModalBottomSheet<T>(
  context: context,
  backgroundColor: EduColors.surface,
  isScrollControlled: true,
  showDragHandle: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(EduRadii.card)),
  ),
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.7,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(title, style: ScheduleText.h3),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            children: [
              for (final option in options)
                ListTile(
                  enabled: option.enabled,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(EduRadii.inner),
                  ),
                  selected: option.value == selected,
                  selectedTileColor: EduColors.raised,
                  title: Text(
                    option.title,
                    style: ScheduleText.bodyM.copyWith(
                      color: option.enabled ? EduColors.text : EduColors.muted,
                    ),
                  ),
                  subtitle: option.subtitle == null
                      ? null
                      : Text(option.subtitle!, style: ScheduleText.caption),
                  trailing: option.value == selected
                      ? const ScheduleIcon(ScheduleIcons.check)
                      : null,
                  onTap: () => Navigator.of(context).pop(option.value),
                ),
            ],
          ),
        ),
      ],
    ),
  ),
);

/// `Mobile2/Dialog` tipe Destructive. Mengembalikan `true` bila dikonfirmasi.
Future<bool> showScheduleConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  String cancelLabel = 'Kembali',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: EduColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 342),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: ScheduleText.h3),
              const SizedBox(height: 16),
              Text(body, style: ScheduleText.bodyM),
              const SizedBox(height: 16),
              ScheduleButton(
                label: confirmLabel,
                intent: ButtonIntent.danger,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 16),
              ScheduleButton(
                label: cancelLabel,
                intent: ButtonIntent.secondary,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Pesan singkat bergaya Forest di bawah layar.
/// Sesi login berakhir di tengah alur jadwal (form/detail).
///
/// Kembali ke tab Jadwal, yang kini menampilkan ajakan masuk, dan buang isian
/// yang belum terkirim seperti form keamanan di modul akun.
void closeScheduleFlowForLogin(BuildContext context) {
  showScheduleSnack(
    context,
    'Sesi kamu berakhir. Masuk kembali untuk melanjutkan.',
  );
  Navigator.of(context).popUntil((route) => route.isFirst);
}

void showScheduleSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: EduColors.raised,
        content: Text(
          message,
          style: ScheduleText.bodyM.copyWith(color: EduColors.text),
        ),
      ),
    );
}

import 'package:flutter/material.dart';

import '../account/account_controller.dart';
import '../education/education_theme.dart';
import 'schedule_api.dart';
import 'schedule_detail_page.dart';
import 'schedule_form_page.dart';
import 'schedule_models.dart';
import 'widgets/schedule_widgets.dart';

/// Tab Jadwal (modul Penyetoran & Penjemputan).
///
/// Menampilkan layar Figma `Flutter/Jadwal/Daftar` dan, lewat
/// "Riwayat setoran", `Flutter/Jadwal/Riwayat`. Data diambil dari
/// `/api/v1/jadwal/` memakai sesi login [accountController]; tamu atau sesi
/// yang berakhir melihat ajakan masuk tanpa permintaan ke server.
class SchedulePage extends StatefulWidget {
  const SchedulePage({
    super.key,
    this.repository,
    this.accountController,
    this.onOpenProfile,
  });

  /// Sumber data; bawaan [ScheduleApi] dengan transport sesi
  /// [accountController].
  final ScheduleRepository? repository;

  /// Status login bersama dari app shell. Tanpa controller, halaman langsung
  /// memuat data dan mengandalkan respons server.
  final AccountController? accountController;

  /// Membuka tab Profil (tombol profil di app bar dan ajakan masuk).
  final VoidCallback? onOpenProfile;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

/// Ringkasan status akun yang relevan bagi data jadwal.
enum _AccessState { pending, guest, expired, allowed }

class _SchedulePageState extends State<SchedulePage> {
  late final ScheduleRepository _repository =
      widget.repository ??
      ScheduleApi(transport: widget.accountController?.api.transport);
  List<Schedule>? _schedules;
  ScheduleException? _error;
  bool _loading = true;
  bool _showHistory = false;

  /// Identitas akun yang memiliki [_schedules]; berubah → data dibuang.
  String? _owner;

  /// `null` sampai status akun pertama kali dibaca.
  _AccessState? _access;

  /// Menandai permintaan terbaru agar hasil lama (akun sebelumnya) diabaikan.
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    final account = widget.accountController;
    if (account == null) {
      _access = _AccessState.allowed;
      _load();
    } else {
      account.addListener(_onAccountChanged);
      _applyAccount(account);
    }
  }

  @override
  void dispose() {
    widget.accountController?.removeListener(_onAccountChanged);
    final repository = _repository;
    if (widget.repository == null && repository is ScheduleApi) {
      repository.close();
    }
    super.dispose();
  }

  static _AccessState _accessOf(AuthenticationStateView account) =>
      switch (account.authStatus) {
        AuthStatus.initial || AuthStatus.restoring => _AccessState.pending,
        AuthStatus.guest => _AccessState.guest,
        AuthStatus.expired => _AccessState.expired,
        // `unavailable`: sesi mungkin masih ada, biarkan server memutuskan.
        AuthStatus.authenticated ||
        AuthStatus.unavailable => _AccessState.allowed,
      };

  void _onAccountChanged() {
    if (mounted) _applyAccount(widget.accountController!);
  }

  void _applyAccount(AuthenticationStateView account) {
    final access = _accessOf(account);
    final owner = account.profile?.username ?? _owner;
    final ownerChanged =
        account.profile != null && account.profile!.username != _owner;
    if (access == _access && !ownerChanged) return;

    final previous = _access;
    _access = access;
    if (access != _AccessState.allowed || ownerChanged) {
      // Data milik akun lain/sesi lama tidak boleh tetap tampil.
      _ticket++;
      _schedules = null;
      _error = null;
      _showHistory = false;
    }
    switch (access) {
      case _AccessState.pending:
        _setStateSafe(() => _loading = true);
      case _AccessState.guest || _AccessState.expired:
        _owner = null;
        _setStateSafe(() => _loading = false);
      case _AccessState.allowed:
        _owner = owner;
        if (ownerChanged || previous != _AccessState.allowed) _load();
    }
  }

  void _setStateSafe(VoidCallback update) {
    if (mounted) setState(update);
  }

  bool get _canLoad => _access == _AccessState.allowed;

  Future<void> _load() async {
    if (!_canLoad) return;
    final ticket = ++_ticket;
    _setStateSafe(() {
      _loading = true;
      _error = null;
    });
    try {
      final schedules = await _repository.list();
      if (!mounted || ticket != _ticket) return;
      setState(() => _schedules = schedules);
    } on ScheduleException catch (error) {
      if (!mounted || ticket != _ticket) return;
      setState(() => _error = error);
    } finally {
      if (mounted && ticket == _ticket) setState(() => _loading = false);
    }
  }

  List<Schedule> get _upcoming =>
      (_schedules ?? const <Schedule>[]).where((s) => s.isUpcoming).toList()
        ..sort((a, b) => a.compareTo(b));

  List<Schedule> get _finished =>
      (_schedules ?? const <Schedule>[]).where((s) => !s.isUpcoming).toList()
        ..sort((a, b) => b.compareTo(a));

  Future<void> _openForm() async {
    final created = await Navigator.of(context).push<Schedule>(
      MaterialPageRoute(
        builder: (_) => ScheduleFormPage(repository: _repository),
      ),
    );
    if (created == null || !mounted) return;
    showScheduleSnack(context, 'Jadwal setoran berhasil dikonfirmasi.');
    await _load();
  }

  Future<void> _openDetail(Schedule schedule) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ScheduleDetailPage(repository: _repository, initial: schedule),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  void _setHistory(bool value) => setState(() => _showHistory = value);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_showHistory,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && _showHistory) _setHistory(false);
    },
    child: ColoredBox(
      color: EduColors.page,
      child: Column(
        children: [
          _showHistory
              ? ScheduleAppBar(
                  title: 'Riwayat setoran',
                  subtitle: 'Langkah kecil yang sudah selesai.',
                  onBack: () => _setHistory(false),
                )
              : ScheduleAppBar(
                  title: 'Jadwal setoran',
                  subtitle: 'Bawa barang di waktu yang pas.',
                  onProfile: widget.onOpenProfile,
                ),
          Expanded(
            child: ScheduleScrollBody(
              onRefresh: _load,
              children: _showHistory ? _historyContent() : _listContent(),
            ),
          ),
        ],
      ),
    ),
  );

  List<Widget> _stateContent() {
    if (_access == _AccessState.guest || _access == _AccessState.expired) {
      return [_loginPrompt(expired: _access == _AccessState.expired)];
    }
    if (_loading && _schedules == null) {
      return const [_LoadingCard()];
    }
    final error = _error;
    if (error != null && _schedules == null) {
      return [
        error.requiresLogin
            ? _loginPrompt(message: error.message)
            : _MessageCard(
                title: 'Jadwal belum termuat',
                body: error.message,
                actionLabel: 'Coba lagi',
                onAction: _load,
              ),
      ];
    }
    return const [];
  }

  Widget _loginPrompt({bool expired = false, String? message}) => _MessageCard(
    title: expired ? 'Sesi kamu berakhir.' : 'Masuk dulu, yuk.',
    body:
        message ??
        (expired
            ? 'Masuk kembali ke akun KelolaKita untuk melihat dan membuat '
                  'jadwal setoran.'
            : 'Masuk ke akun KelolaKita untuk melihat dan membuat jadwal '
                  'setoran.'),
    actionLabel: widget.onOpenProfile == null ? null : 'Buka profil',
    onAction: widget.onOpenProfile,
  );

  List<Widget> _listContent() {
    final state = _stateContent();
    if (state.isNotEmpty) return state;

    final upcoming = _upcoming;
    final next = upcoming.isEmpty ? null : upcoming.first;
    return [
      if (next == null)
        const _EmptyNextCard()
      else
        _NextDropoffCard(schedule: next, onTap: () => _openDetail(next)),
      ScheduleButton(label: 'Buat jadwal setoran', onPressed: _openForm),
      if (upcoming.length > 1) ...[
        const ScheduleSectionHeader('Jadwal mendatang lainnya'),
        for (final schedule in upcoming.skip(1))
          _ScheduleRow(schedule: schedule, onTap: () => _openDetail(schedule)),
      ],
      const ScheduleSectionHeader('Aktivitas lainnya'),
      ScheduleListRow(
        icon: ScheduleIcons.calendar,
        title: 'Riwayat setoran',
        subtitle: 'Lihat kontribusi sebelumnya',
        trailing: ListRowTrailing.chevron,
        onTap: () => _setHistory(true),
      ),
    ];
  }

  List<Widget> _historyContent() {
    final state = _stateContent();
    if (state.isNotEmpty) return state;

    final finished = _finished;
    final groups = <String, List<Schedule>>{};
    for (final schedule in finished) {
      groups
          .putIfAbsent(ScheduleDates.monthYear(schedule.date), () => [])
          .add(schedule);
    }
    return [
      const ScheduleForestCard(
        children: [
          Text('Terima kasih\nsudah berbagi.', style: ScheduleText.title),
          Text(
            'Setiap barang yang dimanfaatkan kembali memberi kesempatan baru.',
            style: ScheduleText.bodyM,
          ),
        ],
      ),
      if (finished.isEmpty)
        const Text(
          'Belum ada setoran yang selesai. Jadwal yang sudah lewat akan '
          'tercatat di sini.',
          style: ScheduleText.bodyM,
        ),
      for (final entry in groups.entries) ...[
        ScheduleSectionHeader(entry.key),
        for (final schedule in entry.value)
          ScheduleListRow(
            icon: ScheduleIcons.check,
            title: schedule.itemSummary,
            subtitle:
                '${ScheduleDates.shortDayMonth(schedule.date)} · '
                '${schedule.placeTitle}',
            status: '${schedule.items.length} barang disetor',
            onTap: () => _openDetail(schedule),
          ),
      ],
      ScheduleButton(
        label: 'Lihat jadwal mendatang',
        intent: ButtonIntent.secondary,
        onPressed: () => _setHistory(false),
      ),
    ];
  }
}

/// Kartu "Jadwal berikutnya" pada `Flutter/Jadwal/Daftar`.
class _NextDropoffCard extends StatelessWidget {
  const _NextDropoffCard({required this.schedule, required this.onTap});

  final Schedule schedule;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ScheduleForestCard(
    children: [
      const ScheduleBadge('Jadwal berikutnya'),
      Text(ScheduleDates.dayMonth(schedule.date), style: ScheduleText.title),
      Text(schedule.dayAndTime, style: ScheduleText.bodyL),
      ScheduleListRow(
        icon: ScheduleIcons.mapPin,
        title: schedule.placeTitle,
        subtitle: schedule.placeSubtitle,
        status: '${schedule.items.length} barang siap disetor',
        statusColor: EduColors.warning,
        trailing: ListRowTrailing.chevron,
        onTap: onTap,
      ),
    ],
  );
}

class _EmptyNextCard extends StatelessWidget {
  const _EmptyNextCard();

  @override
  Widget build(BuildContext context) => const ScheduleForestCard(
    children: [
      ScheduleBadge('Belum ada jadwal', tone: BadgeTone.neutral),
      Text('Pilih waktu setoran.', style: ScheduleText.title),
      Text(
        'Barang yang sudah diperiksa bisa langsung dijadwalkan untuk dijemput '
        'atau diantar ke titik setoran.',
        style: ScheduleText.bodyL,
      ),
    ],
  );
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({required this.schedule, required this.onTap});

  final Schedule schedule;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ScheduleListRow(
    icon: ScheduleIcons.calendar,
    title: schedule.itemSummary,
    subtitle:
        '${ScheduleDates.shortDayMonth(schedule.date)} · '
        '${schedule.sessionLabel} · ${schedule.placeTitle}',
    status: schedule.status == ScheduleStatus.locked
        ? 'Terkunci · tidak bisa diubah'
        : 'Terjadwal · ${schedule.methodLabel}',
    statusColor: schedule.status == ScheduleStatus.locked
        ? EduColors.warning
        : EduColors.success,
    trailing: ListRowTrailing.chevron,
    onTap: onTap,
  );
}

/// Pola `Memuat` dari Figma: kalimat singkat dan tombol berstatus loading.
class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Sebentar, kami ambil jadwal terbaru.',
        style: ScheduleText.title,
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: EduColors.surface,
          borderRadius: BorderRadius.circular(EduRadii.card),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScheduleButton(
              label: 'Memuat',
              intent: ButtonIntent.secondary,
              loading: true,
              onPressed: null,
            ),
            SizedBox(height: 12),
            Text('Jadwal setoran segera tampil.', style: ScheduleText.caption),
          ],
        ),
      ),
    ],
  );
}

/// Pola pemulihan (mis. `Koneksi terputus`) untuk error dan ajakan masuk.
class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: EduColors.surface,
          borderRadius: BorderRadius.circular(EduRadii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScheduleIcon(ScheduleIcons.calendar),
            const SizedBox(height: 12),
            Text(title, style: ScheduleText.h2),
            const SizedBox(height: 12),
            Text(body, style: ScheduleText.bodyM),
          ],
        ),
      ),
      if (actionLabel != null && onAction != null) ...[
        const SizedBox(height: 16),
        ScheduleButton(
          label: actionLabel!,
          intent: ButtonIntent.secondary,
          onPressed: onAction,
        ),
      ],
    ],
  );
}

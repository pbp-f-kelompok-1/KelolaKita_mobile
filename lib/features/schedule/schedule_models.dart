/// Model data modul Penyetoran & Penjemputan.
///
/// Mengikuti kontrak `/api/v1/jadwal/` di backend Django
/// (`KelolaKita/docs/schedule/api-contract.md`). Parsing bersifat ketat:
/// field yang hilang atau bertipe salah melempar [FormatException] alih-alih
/// diisi nilai bawaan yang bisa menyembunyikan perubahan kontrak.
library;

T _field<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw FormatException('Field "$key" tidak sesuai kontrak jadwal.');
}

String _string(Map<String, dynamic> json, String key) =>
    _field<String>(json, key);

double? _coordinate(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is num) return value.toDouble();
  throw FormatException('Field "$key" tidak sesuai kontrak jadwal.');
}

List<T> _list<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic>) parse,
) => _field<List<dynamic>>(json, key)
    .map((entry) {
      if (entry is! Map<String, dynamic>) {
        throw FormatException('Isi "$key" tidak sesuai kontrak jadwal.');
      }
      return parse(entry);
    })
    .toList(growable: false);

const _dayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Format tanggal berbahasa Indonesia tanpa bergantung pada paket `intl`.
abstract final class ScheduleDates {
  static DateTime parse(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) throw FormatException('Tanggal "$iso" tidak valid.');
    return DateTime(date.year, date.month, date.day);
  }

  static String iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String dayName(DateTime date) => _dayNames[date.weekday - 1];
  static String monthName(DateTime date) => _monthNames[date.month - 1];

  /// `21 November`
  static String dayMonth(DateTime date) => '${date.day} ${monthName(date)}';

  /// `November 2026`
  static String monthYear(DateTime date) => '${monthName(date)} ${date.year}';

  /// `14 Nov`
  static String shortDayMonth(DateTime date) =>
      '${date.day} ${monthName(date).substring(0, 3)}';

  /// `Sabtu, 21 November 2026`
  static String full(DateTime date) =>
      '${dayName(date)}, ${date.day} ${monthName(date)} ${date.year}';
}

enum ScheduleStatus {
  scheduled('terjadwal'),
  locked('terkunci'),
  finished('selesai');

  const ScheduleStatus(this.value);
  final String value;

  static ScheduleStatus parse(String value) => values.firstWhere(
    (status) => status.value == value,
    orElse: () =>
        throw FormatException('Status jadwal "$value" tidak dikenal.'),
  );
}

/// Menyiapkan URL foto dari server untuk `Image.network`.
///
/// Path relatif (`/media/...`) dilengkapi dengan origin [apiBase], dan URL
/// `http://` ke host yang sama dinaikkan ke HTTPS bila [apiBase] HTTPS (server
/// di balik proxy kerap menulis ulang skema). Kosong/tidak valid → `null`.
String? normalizeScheduleImageUrl(
  String? raw, {
  String apiBase = const String.fromEnvironment('API_BASE_URL'),
}) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  final parsed = Uri.tryParse(trimmed);
  if (parsed == null) return null;
  final base = Uri.tryParse(apiBase.trim());
  final hasBase =
      base != null &&
      base.hasAuthority &&
      const {'http', 'https'}.contains(base.scheme);
  if (!parsed.hasScheme) {
    return hasBase && trimmed.startsWith('/')
        ? base.resolve(trimmed).toString()
        : null;
  }
  if (hasBase &&
      parsed.scheme == 'http' &&
      base.scheme == 'https' &&
      parsed.host == base.host) {
    return parsed
        .replace(scheme: 'https', port: base.hasPort ? base.port : null)
        .toString();
  }
  return trimmed;
}

class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.name,
    required this.category,
    required this.condition,
    required this.handling,
    this.photoUrl,
  });

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    // Server lama belum mengirim `foto_url`; anggap barang tanpa foto.
    final photo = json['foto_url'];
    if (photo != null && photo is! String) {
      throw const FormatException('Field "foto_url" tidak sesuai kontrak.');
    }
    return ScheduleItem(
      id: _string(json, 'id'),
      name: _string(json, 'nama_barang'),
      category: _string(json, 'kategori_barang'),
      condition: _string(json, 'kondisi_barang'),
      handling: _string(json, 'kategori_penanganan'),
      photoUrl: photo as String?,
    );
  }

  /// URL foto pertama barang dari server, atau `null` bila belum ada foto.
  final String? photoUrl;

  /// [photoUrl] yang siap ditampilkan, atau `null` untuk memakai ikon.
  String? get imageUrl => normalizeScheduleImageUrl(photoUrl);

  final String id;
  final String name;
  final String category;
  final String condition;

  /// Kategori penanganan hasil pemeriksaan: Recycle, Reuse, atau Reduce.
  final String handling;
}

class PartnerLocation {
  const PartnerLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.province,
    required this.categoryLabel,
    required this.openHours,
  });

  factory PartnerLocation.fromJson(Map<String, dynamic> json) =>
      PartnerLocation(
        id: _string(json, 'id'),
        name: _string(json, 'name'),
        address: _string(json, 'address'),
        city: _string(json, 'city'),
        province: _string(json, 'province'),
        categoryLabel: _string(json, 'category_label'),
        openHours: _string(json, 'open_hours'),
      );

  final String id;
  final String name;
  final String address;
  final String city;
  final String province;
  final String categoryLabel;
  final String openHours;

  String get area =>
      [city, province].where((part) => part.isNotEmpty).join(', ');
}

class Schedule {
  const Schedule({
    required this.id,
    required this.items,
    required this.method,
    required this.methodLabel,
    required this.date,
    required this.session,
    required this.sessionLabel,
    required this.sessionTime,
    required this.recipientName,
    required this.phone,
    required this.pickupAddress,
    required this.latitude,
    required this.longitude,
    required this.location,
    required this.notes,
    required this.status,
    required this.canEdit,
    required this.canCancel,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) {
    final location = json['lokasi_mitra'];
    if (location != null && location is! Map<String, dynamic>) {
      throw const FormatException('Field "lokasi_mitra" tidak sesuai kontrak.');
    }
    return Schedule(
      id: _field<int>(json, 'id'),
      items: _list(json, 'barang', ScheduleItem.fromJson),
      method: _string(json, 'metode'),
      methodLabel: _string(json, 'metode_label'),
      date: ScheduleDates.parse(_string(json, 'tanggal')),
      session: _string(json, 'sesi'),
      sessionLabel: _string(json, 'sesi_label'),
      sessionTime: _string(json, 'sesi_waktu'),
      recipientName: _string(json, 'nama_penerima'),
      phone: _string(json, 'nomor_hp'),
      pickupAddress: _string(json, 'alamat_penjemputan'),
      latitude: _coordinate(json, 'alamat_latitude'),
      longitude: _coordinate(json, 'alamat_longitude'),
      location: location == null
          ? null
          : PartnerLocation.fromJson(location as Map<String, dynamic>),
      notes: _string(json, 'notes'),
      status: ScheduleStatus.parse(_string(json, 'status')),
      canEdit: _field<bool>(json, 'can_edit'),
      canCancel: _field<bool>(json, 'can_cancel'),
    );
  }

  final int id;
  final List<ScheduleItem> items;
  final String method;
  final String methodLabel;
  final DateTime date;
  final String session;
  final String sessionLabel;
  final String sessionTime;
  final String recipientName;
  final String phone;
  final String pickupAddress;
  final double? latitude;
  final double? longitude;
  final PartnerLocation? location;
  final String notes;
  final ScheduleStatus status;
  final bool canEdit;
  final bool canCancel;

  bool get isCourier => method == ScheduleMethods.courier;
  bool get isUpcoming => status != ScheduleStatus.finished;

  /// Kode tampilan, misalnya `JDW-0021`.
  String get code => 'JDW-${id.toString().padLeft(4, '0')}';

  /// `Sabtu · 08.00–11.30`
  String get dayAndTime => '${ScheduleDates.dayName(date)} · $sessionTime';

  /// Judul tempat setoran: lokasi mitra, atau "Dijemput kurir".
  String get placeTitle => location?.name ?? methodLabel;

  /// Keterangan tempat: wilayah lokasi mitra, atau alamat penjemputan.
  String get placeSubtitle => location?.area ?? pickupAddress;

  /// Ringkasan nama barang: `Botol plastik`, `Botol plastik dan 2 lainnya`.
  String get itemSummary {
    if (items.isEmpty) return 'Setoran';
    if (items.length == 1) return items.first.name;
    return '${items.first.name} dan ${items.length - 1} lainnya';
  }

  /// Urutan kronologis berdasarkan tanggal lalu sesi (pagi sebelum siang).
  int compareTo(Schedule other) {
    final byDate = date.compareTo(other.date);
    return byDate != 0 ? byDate : session.compareTo(other.session);
  }
}

abstract final class ScheduleMethods {
  static const courier = 'kurir';
  static const dropOff = 'titik';
}

class MethodOption {
  const MethodOption({
    required this.value,
    required this.label,
    required this.description,
    required this.infoTitle,
    required this.infoBody,
  });

  factory MethodOption.fromJson(Map<String, dynamic> json) => MethodOption(
    value: _string(json, 'value'),
    label: _string(json, 'label'),
    description: _string(json, 'deskripsi'),
    infoTitle: _string(json, 'info_judul'),
    infoBody: _string(json, 'info_isi'),
  );

  final String value;
  final String label;
  final String description;
  final String infoTitle;
  final String infoBody;
}

class SessionOption {
  const SessionOption({
    required this.value,
    required this.label,
    required this.time,
  });

  factory SessionOption.fromJson(Map<String, dynamic> json) => SessionOption(
    value: _string(json, 'value'),
    label: _string(json, 'label'),
    time: _string(json, 'waktu'),
  );

  final String value;
  final String label;
  final String time;
}

class SessionSlot {
  const SessionSlot({required this.remaining, required this.passed});

  factory SessionSlot.fromJson(Map<String, dynamic> json) => SessionSlot(
    remaining: _field<int>(json, 'sisa'),
    passed: _field<bool>(json, 'lewat'),
  );

  final int remaining;
  final bool passed;

  bool get available => remaining > 0 && !passed;
}

class DateOption {
  const DateOption({
    required this.date,
    required this.label,
    required this.slots,
  });

  factory DateOption.fromJson(Map<String, dynamic> json) {
    final slots = _field<Map<String, dynamic>>(json, 'sesi');
    return DateOption(
      date: ScheduleDates.parse(_string(json, 'iso')),
      label: _string(json, 'label'),
      slots: {
        for (final entry in slots.entries)
          entry.key: entry.value is Map<String, dynamic>
              ? SessionSlot.fromJson(entry.value as Map<String, dynamic>)
              : throw const FormatException('Slot sesi tidak sesuai kontrak.'),
      },
    );
  }

  final DateTime date;
  final String label;
  final Map<String, SessionSlot> slots;

  String get iso => ScheduleDates.iso(date);
  bool get hasAvailableSlot => slots.values.any((slot) => slot.available);
}

class ScheduleOptions {
  const ScheduleOptions({
    required this.methods,
    required this.sessions,
    required this.dates,
    required this.items,
    required this.locations,
    required this.editing,
  });

  factory ScheduleOptions.fromJson(Map<String, dynamic> json) {
    final editing = json['jadwal'];
    if (editing != null && editing is! Map<String, dynamic>) {
      throw const FormatException('Field "jadwal" tidak sesuai kontrak.');
    }
    return ScheduleOptions(
      methods: _list(json, 'metode', MethodOption.fromJson),
      sessions: _list(json, 'sesi', SessionOption.fromJson),
      dates: _list(json, 'tanggal', DateOption.fromJson),
      items: _list(json, 'barang', ScheduleItem.fromJson),
      locations: _list(json, 'lokasi_mitra', PartnerLocation.fromJson),
      editing: editing == null
          ? null
          : Schedule.fromJson(editing as Map<String, dynamic>),
    );
  }

  final List<MethodOption> methods;
  final List<SessionOption> sessions;
  final List<DateOption> dates;
  final List<ScheduleItem> items;
  final List<PartnerLocation> locations;
  final Schedule? editing;
}

/// Isian form jadwal yang dikirim ke `POST`/`PUT /api/v1/jadwal/`.
class ScheduleDraft {
  const ScheduleDraft({
    required this.itemIds,
    required this.method,
    required this.date,
    required this.session,
    required this.recipientName,
    required this.phone,
    required this.pickupAddress,
    required this.locationId,
    required this.notes,
  });

  final List<String> itemIds;
  final String method;
  final String date;
  final String session;
  final String recipientName;
  final String phone;
  final String pickupAddress;
  final String? locationId;
  final String notes;

  Map<String, dynamic> toJson() => {
    'barang': itemIds,
    'metode': method,
    'tanggal': date,
    'sesi': session,
    'nama_penerima': recipientName,
    'nomor_hp': phone,
    'alamat_penjemputan': method == ScheduleMethods.courier
        ? pickupAddress
        : '',
    'lokasi_mitra': method == ScheduleMethods.dropOff ? locationId : null,
    'notes': notes,
  };
}

import 'package:kelolakita_mobile/features/schedule/schedule_api.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_models.dart';

const itemJson = {
  'id': '11111111-1111-1111-1111-111111111111',
  'nama_barang': 'Botol plastik',
  'kategori_barang': 'Plastik',
  'kondisi_barang': 'Layak pakai',
  'kategori_penanganan': 'Recycle',
};

const locationJson = {
  'id': '22222222-2222-2222-2222-222222222222',
  'name': 'Bank Sampah Melati',
  'address': 'Jl. Melati 5',
  'city': 'Tebet',
  'province': 'Jakarta Selatan',
  'category': 'bank_sampah',
  'category_label': 'Bank Sampah',
  'open_hours': '08.00-16.00',
  'contact_person': '08123456789',
  'latitude': -6.2,
  'longitude': 106.8,
};

Map<String, dynamic> scheduleJson({
  int id = 21,
  String tanggal = '2026-11-21',
  String sesi = 'pagi',
  String status = 'terjadwal',
  String metode = 'titik',
  List<Map<String, dynamic>> barang = const [itemJson],
}) => {
  'id': id,
  'barang': barang,
  'metode': metode,
  'metode_label': metode == 'kurir' ? 'Dijemput kurir' : 'Antar sendiri',
  'tanggal': tanggal,
  'sesi': sesi,
  'sesi_label': sesi == 'pagi' ? 'Pagi' : 'Siang',
  'sesi_waktu': sesi == 'pagi' ? '08.00–11.30' : '13.00–16.30',
  'nama_penerima': 'Budi',
  'nomor_hp': '08123456789',
  'alamat_penjemputan': metode == 'kurir' ? 'Jl. Kenanga 1' : '',
  'alamat_latitude': null,
  'alamat_longitude': null,
  'lokasi_mitra': metode == 'titik' ? locationJson : null,
  'notes': '',
  'status': status,
  'can_edit': status == 'terjadwal',
  'can_cancel': status == 'terjadwal',
  'created_at': '2026-11-01T10:00:00+07:00',
};

Map<String, dynamic> optionsJson({
  List<Map<String, dynamic>> barang = const [itemJson],
  Map<String, dynamic>? jadwal,
}) => {
  'metode': [
    {
      'value': 'kurir',
      'label': 'Dijemput kurir',
      'deskripsi': 'Dari alamat utama',
      'info_judul': 'Estimasi kedatangan',
      'info_isi': 'Kurir akan menghubungi 15–30 menit sebelum tiba.',
    },
    {
      'value': 'titik',
      'label': 'Antar sendiri',
      'deskripsi': 'Ke lokasi mitra',
      'info_judul': 'Info penyerahan',
      'info_isi': 'Antarkan barang ke titik setoran terdekat.',
    },
  ],
  'sesi': [
    {'value': 'pagi', 'label': 'Pagi', 'waktu': '08.00–11.30'},
    {'value': 'siang', 'label': 'Siang', 'waktu': '13.00–16.30'},
  ],
  'tanggal': [
    {
      'iso': '2026-11-20',
      'label': 'Jumat, 20 November 2026',
      'sesi': {
        'pagi': {'sisa': 0, 'lewat': false},
        'siang': {'sisa': 0, 'lewat': false},
      },
    },
    {
      'iso': '2026-11-21',
      'label': 'Sabtu, 21 November 2026',
      'sesi': {
        'pagi': {'sisa': 0, 'lewat': false},
        'siang': {'sisa': 3, 'lewat': false},
      },
    },
  ],
  'barang': barang,
  'lokasi_mitra': [locationJson],
  'kuota_per_sesi': {'pagi': 5, 'siang': 5},
  'batas_ubah_jam': 12,
  'jadwal': jadwal,
};

/// Repository palsu yang mencatat panggilan untuk test halaman.
class FakeScheduleRepository implements ScheduleRepository {
  FakeScheduleRepository({
    List<Schedule>? schedules,
    ScheduleOptions? options,
    this.listError,
  }) : schedules = schedules ?? [],
       optionsValue = options ?? ScheduleOptions.fromJson(optionsJson());

  List<Schedule> schedules;
  ScheduleOptions optionsValue;
  ScheduleException? listError;
  ScheduleException? createError;
  ScheduleException? cancelError;
  final List<ScheduleDraft> created = [];
  final List<int> cancelled = [];
  int listCalls = 0;

  @override
  Future<List<Schedule>> list({ScheduleStatus? status}) async {
    listCalls++;
    if (listError != null) throw listError!;
    return List.of(schedules);
  }

  @override
  Future<ScheduleOptions> options({int? editingId}) async => optionsValue;

  @override
  Future<Schedule> detail(int id) async =>
      schedules.firstWhere((schedule) => schedule.id == id);

  @override
  Future<Schedule> create(ScheduleDraft draft) async {
    if (createError != null) throw createError!;
    created.add(draft);
    final schedule = Schedule.fromJson(
      scheduleJson(id: 99, tanggal: draft.date, sesi: draft.session),
    );
    schedules.add(schedule);
    return schedule;
  }

  @override
  Future<Schedule> update(int id, ScheduleDraft draft) async =>
      schedules.firstWhere((schedule) => schedule.id == id);

  @override
  Future<void> cancel(int id) async {
    if (cancelError != null) throw cancelError!;
    cancelled.add(id);
    schedules.removeWhere((schedule) => schedule.id == id);
  }
}

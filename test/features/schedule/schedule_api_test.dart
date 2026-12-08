import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_transport.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_api.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_models.dart';

import 'schedule_test_data.dart';

class _Call {
  _Call(this.method, this.path, this.body, this.unsafe);
  final String method;
  final String path;
  final Map<String, dynamic>? body;
  final bool unsafe;
}

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

class _MemorySessionStore implements SessionStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  late List<_Call> calls;
  late http.Response Function(_Call) reply;

  ScheduleApi api() => ScheduleApi(
    request: (method, path, {jsonBody, unsafe = false}) async {
      final call = _Call(method, path, jsonBody, unsafe);
      calls.add(call);
      return reply(call);
    },
  );

  setUp(() => calls = []);

  test('list memetakan jadwal dan filter status', () async {
    reply = (_) => _json({
      'jadwal': [scheduleJson(), scheduleJson(id: 22, status: 'selesai')],
      'filter_status': '',
    });

    final all = await api().list();
    await api().list(status: ScheduleStatus.finished);

    expect(calls.map((c) => c.path), [
      '/api/v1/jadwal/',
      '/api/v1/jadwal/?status=selesai',
    ]);
    expect(all.first.code, 'JDW-0021');
    expect(all.first.placeTitle, 'Bank Sampah Melati');
    expect(all.first.placeSubtitle, 'Tebet, Jakarta Selatan');
    expect(all.first.dayAndTime, 'Sabtu · 08.00–11.30');
    expect(all.last.status, ScheduleStatus.finished);
  });

  test('options mode ubah meminta ?jadwal= dan membaca slot', () async {
    reply = (_) => _json(optionsJson(jadwal: scheduleJson()));

    final options = await api().options(editingId: 21);

    expect(calls.single.path, '/api/v1/jadwal/opsi/?jadwal=21');
    expect(options.editing?.id, 21);
    expect(options.dates.first.hasAvailableSlot, isFalse);
    expect(options.dates.last.slots['siang']?.remaining, 3);
  });

  test(
    'create mengirim JSON tulis dan mengosongkan field yang tak relevan',
    () async {
      reply = (_) => _json({'jadwal': scheduleJson(id: 30)}, 201);

      final saved = await api().create(
        const ScheduleDraft(
          itemIds: ['a'],
          method: ScheduleMethods.dropOff,
          date: '2026-11-21',
          session: 'siang',
          recipientName: 'Budi',
          phone: '0812',
          pickupAddress: 'sisa ketikan',
          locationId: 'loc',
          notes: '',
        ),
      );

      final call = calls.single;
      expect(call.method, 'POST');
      expect(call.unsafe, isTrue);
      expect(call.body?['lokasi_mitra'], 'loc');
      expect(call.body?['alamat_penjemputan'], '');
      expect(saved.id, 30);
    },
  );

  test('validation_error dipetakan ke error per field', () async {
    reply = (_) => _json({
      'code': 'validation_error',
      'errors': {
        'nomor_hp': ['Gunakan format nomor HP Indonesia.'],
      },
    }, 400);

    final error = await api()
        .update(
          21,
          const ScheduleDraft(
            itemIds: ['a'],
            method: 'kurir',
            date: '2026-11-21',
            session: 'pagi',
            recipientName: 'Budi',
            phone: '07',
            pickupAddress: 'Jl. A',
            locationId: null,
            notes: '',
          ),
        )
        .then<ScheduleException?>(
          (_) => null,
          onError: (Object e) => e as ScheduleException,
        );

    expect(calls.single.method, 'PUT');
    expect(error?.code, 'validation_error');
    expect(error?.fieldErrors['nomor_hp'], [
      'Gunakan format nomor HP Indonesia.',
    ]);
  });

  test(
    'error server lain memakai detail dan menandai kebutuhan login',
    () async {
      reply = (_) => _json({
        'code': 'authentication_required',
        'detail': 'Authentication required.',
      }, 403);
      await expectLater(
        api().list(),
        throwsA(
          isA<ScheduleException>().having(
            (e) => e.requiresLogin,
            'login',
            isTrue,
          ),
        ),
      );

      reply = (_) => _json({
        'code': 'session_full',
        'detail': 'Sesi yang dipilih sudah penuh, silakan pilih sesi lain.',
      }, 409);
      await expectLater(
        api().detail(21),
        throwsA(
          isA<ScheduleException>()
              .having((e) => e.code, 'code', 'session_full')
              .having((e) => e.message, 'message', contains('penuh')),
        ),
      );
    },
  );

  test('cancel menerima 204 tanpa body', () async {
    reply = (_) => http.Response('', 204);
    await api().cancel(21);
    expect(calls.single.method, 'DELETE');
    expect(calls.single.path, '/api/v1/jadwal/21/');
  });

  test('respons yang melanggar kontrak menjadi ScheduleException', () async {
    reply = (_) => _json({
      'jadwal': [
        {'id': 'bukan-angka'},
      ],
    });
    await expectLater(api().list(), throwsA(isA<ScheduleException>()));
  });

  test(
    'transport sesi bersama mengambil CSRF sebelum menulis',
    () async {
      final requests = <http.BaseRequest>[];
      final transport = AccountTransport(
        baseUrl: 'http://127.0.0.1:8765',
        store: _MemorySessionStore(),
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path == '/api/v1/accounts/csrf/') {
            return http.Response(
              jsonEncode({'csrf_token': 'masked'}),
              200,
              headers: {'set-cookie': 'csrftoken=raw; Path=/; SameSite=Lax'},
            );
          }
          return _json({'jadwal': scheduleJson()}, 201);
        }),
      );

      await ScheduleApi(transport: transport).create(
        const ScheduleDraft(
          itemIds: ['a'],
          method: 'kurir',
          date: '2026-11-21',
          session: 'pagi',
          recipientName: 'Budi',
          phone: '0812',
          pickupAddress: 'Jl. A',
          locationId: null,
          notes: '',
        ),
      );

      expect(requests.map((r) => r.url.path), [
        '/api/v1/accounts/csrf/',
        '/api/v1/jadwal/',
      ]);
      final write = requests.last;
      expect(write.headers['X-CSRFToken'], 'masked');
      expect(write.headers['Cookie'], 'csrftoken=raw');
      expect(write.headers['Content-Type'], startsWith('application/json'));
    },
  );

  test('transport tanpa API_BASE_URL memberi pesan yang jelas', () async {
    final transport = AccountTransport(
      baseUrl: '',
      store: _MemorySessionStore(),
      client: MockClient((_) async => http.Response('', 500)),
    );
    await expectLater(
      ScheduleApi(transport: transport).list(),
      throwsA(
        isA<ScheduleException>().having(
          (e) => e.message,
          'message',
          contains('API_BASE_URL'),
        ),
      ),
    );
  });
}

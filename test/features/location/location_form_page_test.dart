import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

// Import relatif agar tes dapat memuat file tanpa mengandalkan nama package.
import 'package:kelolakita_mobile/features/location/location_form_page.dart';

/// Form memakai ListView yang membangun anak secara lazy, dan `validate()`
/// hanya memeriksa field yang sedang terbangun. Layar tinggi memastikan semua
/// field dan tombol simpan ikut terbangun tanpa perlu menggulir.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('LocationFormPage', () {
    testWidgets('menampilkan pesan validasi jika field wajib kosong', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: LocationFormPage(
            initial: {'location': const LatLng(-6.2088, 106.8456)},
          ),
        ),
      );

      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Nama lokasi wajib diisi'), findsOneWidget);
      expect(find.text('Wilayah wajib diisi'), findsOneWidget);
      expect(find.text('Alamat wajib diisi'), findsOneWidget);
    });

    testWidgets('memuat data awal untuk mode edit', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LocationFormPage(
            initial: {
              'name': 'Bank Sampah Melati',
              'area': 'Tebet',
              'address': 'Jl. Melati No. 10',
              'description': 'Menerima sampah plastik',
              'openUntil': '16.00',
              'type': DropPointType.bankSampah,
              'location': const LatLng(-6.2, 106.8),
            },
          ),
        ),
      );

      expect(find.text('Edit titik setoran'), findsOneWidget);
      expect(find.text('Bank Sampah Melati'), findsOneWidget);
      expect(find.text('Tebet'), findsOneWidget);
      expect(find.text('Jl. Melati No. 10'), findsOneWidget);
    });

    testWidgets('menyimpan data form dan mengembalikan hasil', (tester) async {
      _useTallScreen(tester);
      Map<String, dynamic>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context)
                      .push<Map<String, dynamic>>(
                        MaterialPageRoute(
                          builder: (_) => LocationFormPage(
                            initial: {
                              'location': const LatLng(-6.2088, 106.8456),
                            },
                          ),
                        ),
                      );
                },
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka form'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama lokasi'),
        '  Bank Sampah Melati  ',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Wilayah'),
        ' Tebet ',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Alamat lengkap'),
        ' Jl. Melati No. 10 ',
      );

      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!['name'], 'Bank Sampah Melati');
      expect(result!['area'], 'Tebet');
      expect(result!['address'], 'Jl. Melati No. 10');
      expect(result!['type'], DropPointType.bankSampah);
      expect(result!['location'], const LatLng(-6.2088, 106.8456));
    });
  });

  group('DropPointType', () {
    test('memiliki label yang sesuai', () {
      expect(DropPointType.komunitas.label, 'Komunitas');
      expect(DropPointType.bankSampah.label, 'Bank Sampah');
      expect(DropPointType.pantiAsuhan.label, 'Panti Asuhan');
    });
  });
}

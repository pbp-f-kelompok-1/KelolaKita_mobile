import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';
import 'package:kelolakita_mobile/features/location/location_page.dart';

class MockGeolocatorPlatform extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => false;
}

/// Layanan lokasi aktif, sehingga peta ikut tampil (saat gagal, peta diganti
/// pesan error dan `MapController` belum bisa dipakai).
class WorkingGeolocatorPlatform extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    latitude: -6.2,
    longitude: 106.8,
    timestamp: DateTime(2026, 12, 9),
    accuracy: 1,
    altitude: 0,
    altitudeAccuracy: 1,
    heading: 0,
    headingAccuracy: 1,
    speed: 0,
    speedAccuracy: 1,
  );
}

class FakeAccountApi extends AccountApi {
  FakeAccountApi(this.current) : super(baseUrl: 'http://127.0.0.1:8765');

  final AccountProfile? current;

  @override
  Future<AccountProfile?> restore() async => current;

  @override
  Future<void> clearSession() async {}
}

AccountProfile profileWithRole(String role) => AccountProfile(
  username: 'rayna',
  firstName: 'Rayna',
  lastName: 'Kayla',
  email: 'rayna@example.com',
  role: role,
);

Future<AccountController> signedIn(String role) async {
  final controller = AccountController(FakeAccountApi(profileWithRole(role)));
  addTearDown(controller.dispose);
  await controller.initialize();
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockGeolocatorPlatform geolocator;

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'nearby_points_v2': '''
        [
          {
            "name": "Bank Sampah Melati",
            "area": "Tebet",
            "address": "Jl. Melati No. 10",
            "description": "Menerima sampah plastik",
            "distance": "500 m",
            "openUntil": "16.00",
            "type": "bankSampah",
            "lat": -6.2,
            "lng": 106.8
          },
          {
            "name": "Komunitas Hijau",
            "area": "Menteng",
            "address": "Jl. Hijau No. 5",
            "description": "",
            "distance": "1.2 km",
            "openUntil": "17.00",
            "type": "komunitas",
            "lat": -6.19,
            "lng": 106.82
          }
        ]
      ''',
    });

    geolocator = MockGeolocatorPlatform();
    GeolocatorPlatform.instance = geolocator;
  });

  testWidgets('memuat titik tersimpan dan menampilkan error lokasi', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LocationPage()));
    await tester.pumpAndSettle();

    expect(find.text('Bank Sampah Melati'), findsOneWidget);
    expect(find.text('Komunitas Hijau'), findsOneWidget);
    expect(find.text('Location services are disabled.'), findsOneWidget);
  });

  testWidgets('mencari titik berdasarkan nama', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LocationPage()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'melati');
    await tester.pumpAndSettle();

    expect(find.text('Bank Sampah Melati'), findsOneWidget);
    expect(find.text('Komunitas Hijau'), findsNothing);
  });

  testWidgets('memfilter titik berdasarkan jenis', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LocationPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Komunitas'));
    await tester.pumpAndSettle();

    expect(find.text('Komunitas Hijau'), findsOneWidget);
    expect(find.text('Bank Sampah Melati'), findsNothing);
  });

  testWidgets('panel titik hanya menawarkan Edit untuk superuser', (
    tester,
  ) async {
    GeolocatorPlatform.instance = WorkingGeolocatorPlatform();
    final account = await signedIn('superuser');
    await tester.pumpWidget(
      MaterialApp(home: LocationPage(accountController: account)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bank Sampah Melati').first);
    await tester.pumpAndSettle();

    expect(find.text('Lihat detail'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Jl. Melati No. 10'), findsWidgets);
  });

  testWidgets('panel titik untuk tamu dan pengguna biasa tanpa Edit', (
    tester,
  ) async {
    GeolocatorPlatform.instance = WorkingGeolocatorPlatform();
    final account = await signedIn('user');
    await tester.pumpWidget(
      MaterialApp(home: LocationPage(accountController: account)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bank Sampah Melati').first);
    await tester.pumpAndSettle();

    expect(find.text('Lihat detail'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Tambah lokasi'), findsNothing);
  });

  testWidgets('panel titik tamu tanpa akun tidak menampilkan Edit', (
    tester,
  ) async {
    GeolocatorPlatform.instance = WorkingGeolocatorPlatform();
    await tester.pumpWidget(const MaterialApp(home: LocationPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bank Sampah Melati').first);
    await tester.pumpAndSettle();

    expect(find.text('Lihat detail'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
  });
}

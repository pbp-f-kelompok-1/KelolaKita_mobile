import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kelolakita_mobile/features/location/location_page.dart';

class MockGeolocatorPlatform extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => false;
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

  testWidgets('menampilkan panel titik saat kartu dipilih', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LocationPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bank Sampah Melati').first);
    await tester.pumpAndSettle();

    expect(find.text('Lihat detail'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Jl. Melati No. 10'), findsWidgets);
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kelolakita_mobile/features/location/location_detail_page.dart';
import 'package:kelolakita_mobile/features/location/location_form_page.dart';

void main() {
  Widget buildPage({
    String description = 'Menerima sampah plastik dan kertas.',
  }) {
    return MaterialApp(
      home: LocationDetailPage(
        name: 'Bank Sampah Melati',
        type: DropPointType.bankSampah,
        address: 'Jl. Melati No. 10, Tebet',
        openUntil: '16.00',
        distance: '500 m',
        description: description,
      ),
    );
  }

  testWidgets('menampilkan informasi detail lokasi', (tester) async {
    await tester.pumpWidget(buildPage());

    expect(find.text('Detail lokasi'), findsOneWidget);
    expect(find.text('Bank Sampah Melati'), findsOneWidget);
    expect(find.text('Bank Sampah'), findsOneWidget);
    expect(find.text('Jl. Melati No. 10, Tebet'), findsOneWidget);
    expect(find.text('Buka sampai 16.00'), findsOneWidget);
    expect(find.text('500 m'), findsOneWidget);
    expect(find.text('Deskripsi'), findsOneWidget);
    expect(find.text('Menerima sampah plastik dan kertas.'), findsOneWidget);
  });

  testWidgets('menyembunyikan bagian deskripsi jika kosong', (tester) async {
    await tester.pumpWidget(buildPage(description: ''));

    expect(find.text('Deskripsi'), findsNothing);
  });

  testWidgets('menampilkan tombol untuk membuat jadwal setoran', (
    tester,
  ) async {
    await tester.pumpWidget(buildPage());

    expect(find.text('Buat jadwal setoran'), findsOneWidget);
  });
}

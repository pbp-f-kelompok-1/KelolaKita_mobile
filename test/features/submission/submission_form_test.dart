import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/submission/submission_form.dart';

void main() {
  Future<void> chooseOption(
    WidgetTester tester,
    int dropdownIndex,
    String option,
  ) async {
    await tester.tap(
      find.byType(DropdownButtonFormField<String>).at(dropdownIndex),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> tapContinue(WidgetTester tester) async {
    final continueButton = find.text('Lanjutkan');
    await tester.ensureVisible(continueButton);
    await tester.pumpAndSettle();
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
  }

  testWidgets('rejects empty and whitespace-only required fields', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SubmissionForm()));

    await tapContinue(tester);

    expect(find.text('Nama barang tidak boleh kosong.'), findsOneWidget);
    expect(find.text('Pilih kategori barang.'), findsOneWidget);
    expect(find.text('Pilih kondisi barang.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '   \t\n');
    await chooseOption(tester, 0, 'Elektronik');
    await chooseOption(tester, 1, 'Rusak');
    await tapContinue(tester);

    expect(find.text('Nama barang tidak boleh kosong.'), findsOneWidget);
    expect(find.text('Tinjau pengajuan'), findsNothing);
  });

  testWidgets('allows blank optional notes when required fields are valid', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SubmissionForm()));

    await tester.enterText(find.byType(TextFormField).first, 'Meja belajar');
    await chooseOption(tester, 0, 'Elektronik');
    await chooseOption(tester, 1, 'Layak pakai');
    await tapContinue(tester);

    expect(find.text('Tinjau pengajuan'), findsOneWidget);
    expect(find.text('Meja belajar'), findsOneWidget);
  });

  testWidgets('keeps the form scrollable on a narrow screen with keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(const MaterialApp(home: SubmissionForm()));

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tester.ensureVisible(find.text('Catatan tambahan'));
    await tester.ensureVisible(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    expect(find.text('Lanjutkan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

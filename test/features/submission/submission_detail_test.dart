import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/submission/submission_detail.dart';

Widget _detail(String description) => MaterialApp(
  home: SubmissionDetail(
    code: 'id-1',
    dateText: '12 Des 2026',
    itemName: 'Kursi Kayu',
    category: 'Furnitur rumah',
    conditionSummary: 'Layak pakai',
    description: description,
  ),
);

void main() {
  testWidgets('empty notes show a neutral label', (tester) async {
    await tester.pumpWidget(_detail(''));

    expect(find.text('Tidak ada catatan tambahan.'), findsOneWidget);
  });

  testWidgets('filled notes are shown as written', (tester) async {
    await tester.pumpWidget(_detail('Kaki kursi sedikit goyang.'));

    expect(find.text('Kaki kursi sedikit goyang.'), findsOneWidget);
    expect(find.text('Tidak ada catatan tambahan.'), findsNothing);
  });
}

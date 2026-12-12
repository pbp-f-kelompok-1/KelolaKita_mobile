import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/submission/services/api_client.dart';
import 'package:kelolakita_mobile/features/submission/submission_edit.dart';
import 'package:kelolakita_mobile/features/submission/submission_page.dart';

Widget _buildPage(ApiClient apiClient) {
  return MaterialApp(
    home: Scaffold(body: SubmissionPage(apiClient: apiClient)),
  );
}

void main() {
  group('SubmissionPage', () {
    testWidgets('shows a loading indicator while fetching submissions', (
      tester,
    ) async {
      final response = Completer<http.Response>();
      final apiClient = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((_) => response.future),
      );

      await tester.pumpWidget(_buildPage(apiClient));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      response.complete(http.Response('[]', 200));
      await tester.pumpAndSettle();
    });

    testWidgets('shows the empty state when there are no submissions', (
      tester,
    ) async {
      final apiClient = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((_) async => http.Response('[]', 200)),
      );

      await tester.pumpWidget(_buildPage(apiClient));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada pengajuan.'), findsOneWidget);
    });

    testWidgets('person icon opens the profile callback', (tester) async {
      var profileOpened = false;
      final apiClient = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((_) async => http.Response('[]', 200)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SubmissionPage(
              apiClient: apiClient,
              onOpenProfile: () => profileOpened = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.person_outline));

      expect(profileOpened, isTrue);
    });

    testWidgets('retries after an error and displays loaded submissions', (
      tester,
    ) async {
      var requests = 0;
      final apiClient = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((_) async {
          requests++;
          if (requests == 1) return http.Response('{}', 500);
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'nama_barang': 'Meja belajar',
                  'kategori_barang': 'Perabot',
                  'kondisi_barang': 'Baik',
                  'kategori_penanganan': 'Menunggu',
                },
              ],
            }),
            200,
          );
        }),
      );

      await tester.pumpWidget(_buildPage(apiClient));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(requests, 2);
      expect(find.text('Meja belajar'), findsOneWidget);
      expect(find.text('Perabot · Tanggal tidak tersedia'), findsOneWidget);
    });

    testWidgets('opens the tapped submission detail', (tester) async {
      final apiClient = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode([
              {
                'id': 'submission-123',
                'nama_barang': 'Meja belajar',
                'kategori_barang': 'Furnitur rumah',
                'kondisi_barang': 'Layak pakai',
                'catatan_tambahan': 'Ada goresan kecil.',
                'kategori_penanganan': 'Menunggu',
              },
            ]),
            200,
          ),
        ),
      );

      await tester.pumpWidget(_buildPage(apiClient));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meja belajar'));
      await tester.pumpAndSettle();

      expect(find.text('Detail pengajuan'), findsOneWidget);
      expect(
        find.text('submission-123 · Tanggal tidak tersedia'),
        findsOneWidget,
      );
      expect(find.text('Furnitur rumah'), findsOneWidget);
      expect(find.text('Layak pakai'), findsOneWidget);
      expect(find.text('Ada goresan kecil.'), findsOneWidget);
    });

    testWidgets('null notes are shown as a label but edited as empty', (
      tester,
    ) async {
      final apiClient = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode([
              {
                'id': 'submission-123',
                'nama_barang': 'Meja belajar',
                'kategori_barang': 'Furnitur rumah',
                'kondisi_barang': 'Layak pakai',
                'catatan_tambahan': null,
                'kategori_penanganan': 'Menunggu',
              },
            ]),
            200,
          ),
        ),
      );

      await tester.pumpWidget(_buildPage(apiClient));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meja belajar'));
      await tester.pumpAndSettle();

      expect(find.text('Tidak ada catatan tambahan.'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Edit pengajuan'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Edit pengajuan'));
      await tester.pumpAndSettle();

      expect(find.byType(SubmissionEdit), findsOneWidget);
      // Label tampilan tidak boleh masuk ke form edit lalu tersimpan.
      final texts = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((field) => field.controller.text);
      expect(texts, contains('Meja belajar'));
      expect(texts, isNot(contains('Tidak ada catatan tambahan.')));
    });
  });
}

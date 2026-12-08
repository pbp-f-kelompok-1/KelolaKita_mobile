import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/submission/services/api_client.dart';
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
  });
}

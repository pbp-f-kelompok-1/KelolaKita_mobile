import '../account/account_transport.dart';
import '../education/education_api.dart';
import '../education/education_models.dart';
import 'home_models.dart';

class HomeLoadResult {
  const HomeLoadResult({
    required this.snapshot,
    this.noticeMessage,
    this.isConfigMissing = false,
    this.statsUnavailable = false,
  });

  final HomeSnapshot snapshot;
  final String? noticeMessage;
  final bool isConfigMissing;
  final bool statsUnavailable;
}

/// Mengambil ringkasan Beranda secara paralel dari endpoint publik KelolaKita.
class HomeRepository {
  HomeRepository({EducationApi? api, AccountTransport? accountTransport})
    : _ownsApi = api == null,
      _api = api ?? EducationApi(accountTransport: accountTransport);

  final EducationApi _api;
  final bool _ownsApi;

  EducationApi get api => _api;

  Future<HomeLoadResult> load({bool refresh = false}) async {
    if (refresh) _api.clearCache();
    var configMissing = false;
    var failedCount = 0;
    String? firstError;

    Future<T?> fetchSafely<T>(Future<T> Function() loader) async {
      try {
        return await loader();
      } on EducationApiException catch (error) {
        if (error.message.contains('API_BASE_URL')) {
          configMissing = true;
        } else if (error.statusCode != 404) {
          failedCount++;
          firstError ??= error.message;
        }
        return null;
      } catch (_) {
        failedCount++;
        firstError ??= 'Sebagian data Beranda belum dapat dimuat.';
        return null;
      }
    }

    final results = await Future.wait<Object?>([
      fetchSafely(_api.fetchDistributions),
      fetchSafely(_api.fetchPartners),
      fetchSafely(_api.fetchArticles),
      fetchSafely(_api.fetchEvents),
    ]);

    if (configMissing) {
      return const HomeLoadResult(
        snapshot: HomeSnapshot.empty(),
        isConfigMissing: true,
        statsUnavailable: true,
      );
    }

    final distributions = results[0] as DistributionPageResult?;
    final partners = results[1] as PaginatedResult<EducationPartner>?;
    final articles = results[2] as PaginatedResult<EducationArticle>?;
    final events = results[3] as PaginatedResult<EducationEvent>?;

    final allFailed = failedCount >= 4;
    final notice = allFailed
        ? (firstError ?? 'Ringkasan Beranda belum dapat dimuat.')
        : failedCount > 0
        ? 'Sebagian ringkasan belum tampil. Ketuk muat ulang untuk mencoba lagi.'
        : null;

    return HomeLoadResult(
      snapshot: HomeSnapshot(
        stats: HomeImpactStats(
          distributedItems: distributions?.stats.totalQuantity ?? 0,
          activePartners: partners?.count ?? 0,
          publishedArticles: articles?.count ?? 0,
          upcomingEvents: events?.count ?? 0,
        ),
        latestArticle: articles != null && articles.results.isNotEmpty
            ? articles.results.first
            : null,
        nextEvent: events != null && events.results.isNotEmpty
            ? events.results.first
            : null,
        latestDistribution:
            distributions != null && distributions.page.results.isNotEmpty
            ? distributions.page.results.first
            : null,
      ),
      noticeMessage: notice,
      statsUnavailable: allFailed,
    );
  }

  Future<HomeSnapshot> loadSnapshot({bool refresh = false}) async =>
      (await load(refresh: refresh)).snapshot;

  void close() {
    if (_ownsApi) _api.close();
  }
}

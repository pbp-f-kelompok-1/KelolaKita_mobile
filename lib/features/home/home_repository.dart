import '../account/account_transport.dart';
import '../education/education_api.dart';
import '../education/education_models.dart';
import 'home_models.dart';

/// Mengambil ringkasan Beranda secara paralel dari endpoint publik KelolaKita.
class HomeRepository {
  HomeRepository({EducationApi? api, AccountTransport? accountTransport})
    : _ownsApi = api == null,
      _api = api ?? EducationApi(accountTransport: accountTransport);

  final EducationApi _api;
  final bool _ownsApi;

  EducationApi get api => _api;

  Future<HomeSnapshot> loadSnapshot({bool refresh = false}) async {
    if (refresh) _api.clearCache();
    final results = await Future.wait<Object?>([
      _api.fetchDistributions(),
      _api.fetchPartners(),
      _api.fetchArticles(),
      _api.fetchEvents(),
    ]);
    final distributions = results[0]! as DistributionPageResult;
    final partners = results[1]! as PaginatedResult<EducationPartner>;
    final articles = results[2]! as PaginatedResult<EducationArticle>;
    final events = results[3]! as PaginatedResult<EducationEvent>;

    return HomeSnapshot(
      stats: HomeImpactStats(
        distributedItems: distributions.stats.totalQuantity,
        activePartners: partners.count,
        publishedArticles: articles.count,
        upcomingEvents: events.count,
      ),
      latestArticle: articles.results.isNotEmpty
          ? articles.results.first
          : null,
      nextEvent: events.results.isNotEmpty ? events.results.first : null,
      latestDistribution: distributions.page.results.isNotEmpty
          ? distributions.page.results.first
          : null,
    );
  }

  void close() {
    if (_ownsApi) _api.close();
  }
}

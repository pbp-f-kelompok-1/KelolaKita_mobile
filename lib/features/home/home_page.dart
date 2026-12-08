import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../account/account_controller.dart';
import '../account/account_profile.dart';
import '../education/article_detail_page.dart';
import '../education/article_list_page.dart';
import '../education/distribution_list_page.dart';
import '../education/education_api.dart';
import '../education/education_models.dart';
import '../education/event_detail_page.dart';
import '../education/event_list_page.dart';
import '../education/partner_list_page.dart';
import '../education/widgets/education_widgets.dart';
import 'home_assets.dart';
import 'home_models.dart';
import 'home_repository.dart';
import 'widgets/home_closing_cta.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_card.dart';
import 'widgets/home_highlights_section.dart';
import 'widgets/home_impact_section.dart';
import 'widgets/home_member_banner.dart';
import 'widgets/home_paths_section.dart';
import 'widgets/home_quick_actions.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.api,
    this.accountController,
    this.onSelectTab,
    this.mapTileProvider,
  });

  final EducationApi? api;
  final AccountController? accountController;
  final ValueChanged<int>? onSelectTab;
  final TileProvider? mapTileProvider;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeRepository _repository;
  HomeLoadResult _result = const HomeLoadResult(snapshot: HomeSnapshot.empty());
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _repository = HomeRepository(api: widget.api);
    _load();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _load({bool refresh = false, bool showLoading = true}) async {
    if (showLoading && mounted && !_loading) {
      setState(() => _loading = true);
    }
    final result = await _repository.load(refresh: refresh);
    if (!mounted) return;
    setState(() {
      _result = result;
      _loading = false;
    });
  }

  void _selectTab(int index) => widget.onSelectTab?.call(index);

  void _openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openArticleDetail(EducationArticle article) =>
      _openPage(ArticleDetailPage(article: article, api: _repository.api));

  void _openEventDetail(EducationEvent event) => _openPage(
    EventDetailPage(
      event: event,
      api: _repository.api,
      mapTileProvider: widget.mapTileProvider,
    ),
  );

  void _openDistributions() =>
      _openPage(DistributionListPage(api: _repository.api));

  void _openPartners() => _openPage(PartnerListPage(api: _repository.api));

  void _openArticles() => _openPage(ArticleListPage(api: _repository.api));

  void _openEvents() => _openPage(
    EventListPage(
      api: _repository.api,
      mapTileProvider: widget.mapTileProvider,
    ),
  );

  void _handlePathSelect(HomePathSpec path) {
    if (path.id == 'reuse') {
      _openDistributions();
      return;
    }
    _selectTab(path.targetTabIndex);
  }

  String? _impactNotice() {
    if (_result.isConfigMissing) {
      return 'Ringkasan langsung aktif setelah API_BASE_URL dikonfigurasi.';
    }
    return _result.noticeMessage;
  }

  Widget _withAccount(Widget Function(AccountProfile? profile) builder) {
    final controller = widget.accountController;
    if (controller == null) return builder(null);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => builder(controller.profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _load(refresh: true, showLoading: false),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = isEduDesktopWidth(constraints.maxWidth);
          final isUltraWide = constraints.maxWidth >= kEduUltraWideBreakpoint;
          final sectionGap = isUltraWide
              ? 32.0
              : isDesktop
              ? 28.0
              : 22.0;
          final heroGap = isDesktop ? 24.0 : 18.0;

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: eduResponsivePadding(
              constraints.maxWidth,
              top: isDesktop ? 20 : 14,
              bottom: isDesktop ? 40 : 28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _withAccount(
                  (profile) => HomeHeader(
                    profile: profile,
                    onOpenProfile: () => _selectTab(HomeTabIndex.profil),
                  ),
                ),
                SizedBox(height: heroGap),
                HomeHeroCard(
                  onStartSubmission: () => _selectTab(HomeTabIndex.ajukan),
                  onViewLocations: () => _selectTab(HomeTabIndex.lokasi),
                ),
                SizedBox(height: heroGap),
                HomeQuickActions(onSelectTab: _selectTab),
                _withAccount((profile) {
                  if (profile == null) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: sectionGap),
                      HomeMemberBanner(
                        profile: profile,
                        onOpenSchedule: () => _selectTab(HomeTabIndex.jadwal),
                        onOpenProfile: () => _selectTab(HomeTabIndex.profil),
                      ),
                    ],
                  );
                }),
                SizedBox(height: sectionGap),
                HomeImpactSection(
                  stats: _result.snapshot.stats,
                  loading: _loading,
                  statsUnavailable: _result.statsUnavailable,
                  noticeMessage: _impactNotice(),
                  noticeIcon: _result.isConfigMissing
                      ? LucideIcons.slidersHorizontal
                      : LucideIcons.wifiOff,
                  onRetry: _result.isConfigMissing
                      ? null
                      : () => _load(refresh: true),
                  onOpenDistributions: _openDistributions,
                  onOpenPartners: _openPartners,
                  onOpenArticles: _openArticles,
                  onOpenEvents: _openEvents,
                ),
                SizedBox(height: sectionGap),
                HomePathsSection(onSelectPath: _handlePathSelect),
                SizedBox(height: sectionGap),
                HomeHighlightsSection(
                  snapshot: _result.snapshot,
                  loading: _loading,
                  onOpenEducation: () => _selectTab(HomeTabIndex.edukasi),
                  onOpenArticle: _openArticleDetail,
                  onOpenEvent: _openEventDetail,
                  onOpenDistributions: _openDistributions,
                  onRetry:
                      !_result.isConfigMissing &&
                          _result.noticeMessage != null &&
                          !_result.snapshot.hasAnyHighlight
                      ? () => _load(refresh: true)
                      : null,
                ),
                SizedBox(height: sectionGap),
                HomeClosingCta(
                  onStartSubmission: () => _selectTab(HomeTabIndex.ajukan),
                  onOpenSchedule: () => _selectTab(HomeTabIndex.jadwal),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

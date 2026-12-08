import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'article_detail_page.dart';
import 'education_api.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'widgets/education_widgets.dart';

class ArticleListPage extends StatefulWidget {
  const ArticleListPage({
    super.key,
    required this.api,
    this.onSelectArticle,
  });

  final EducationApi api;
  final ValueChanged<EducationArticle>? onSelectArticle;

  @override
  State<ArticleListPage> createState() => _ArticleListPageState();
}

class _ArticleListPageState extends State<ArticleListPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _selectedCategory = '';
  bool _loading = true;
  bool _loadingMore = false;
  String? _errorMessage;
  String? _nextUrl;
  List<EducationArticle> _articles = const [];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.api.fetchArticles(
        query: _searchController.text,
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _articles = result.results;
        _nextUrl = result.next;
        _loading = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Artikel belum bisa dimuat.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final next = _nextUrl;
    if (next == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await widget.api.fetchArticles(nextUrl: next);
      if (!mounted) return;
      setState(() {
        _articles = [..._articles, ...result.results];
        _nextUrl = result.next;
        _loadingMore = false;
      });
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _loadInitial);
  }

  void _resetFilters() {
    _debounce?.cancel();
    _searchController.clear();
    _selectedCategory = '';
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final hasFilter =
        _searchController.text.trim().isNotEmpty || _selectedCategory.isNotEmpty;

    return Scaffold(
      appBar: eduAppBar('Artikel Edukasi'),
      body: RefreshIndicator(
        color: EduColors.primaryButton,
        backgroundColor: EduColors.surface,
        onRefresh: _loadInitial,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final pad = eduResponsivePadding(
              constraints.maxWidth,
              top: 12,
              bottom: 28,
            );
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad.left, pad.top, pad.right, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _searchController,
                          maxLength: 100,
                          textInputAction: TextInputAction.search,
                          style: const TextStyle(color: EduColors.text),
                          onChanged: _onSearchChanged,
                          onSubmitted: (_) {
                            _debounce?.cancel();
                            _loadInitial();
                          },
                          decoration:
                              eduInputDecoration(
                                'Cari artikel',
                                hint: 'Cari judul panduan...',
                              ).copyWith(
                                counterText: '',
                                prefixIcon: const Icon(
                                  LucideIcons.search,
                                  color: EduColors.muted,
                                  size: 18,
                                ),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        tooltip: 'Hapus pencarian',
                                        icon: const Icon(
                                          LucideIcons.x,
                                          color: EduColors.muted,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _debounce?.cancel();
                                          _searchController.clear();
                                          _loadInitial();
                                        },
                                      )
                                    : null,
                              ),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _CategoryChip(
                                label: 'Semua',
                                selected: _selectedCategory.isEmpty,
                                onSelected: () {
                                  setState(() => _selectedCategory = '');
                                  _loadInitial();
                                },
                              ),
                              for (final item in kArticleCategories) ...[
                                const SizedBox(width: 8),
                                _CategoryChip(
                                  label: item.label,
                                  selected: _selectedCategory == item.value,
                                  onSelected: () {
                                    setState(
                                      () => _selectedCategory = item.value,
                                    );
                                    _loadInitial();
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
                if (_loading)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      pad.left,
                      0,
                      pad.right,
                      pad.bottom,
                    ),
                    sliver: const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: EduColors.primaryButton,
                            semanticsLabel: 'Memuat daftar artikel',
                          ),
                        ),
                      ),
                    ),
                  )
                else if (_errorMessage != null)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      pad.left,
                      0,
                      pad.right,
                      pad.bottom,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: EduErrorState(
                        message: _errorMessage!,
                        onRetry: _loadInitial,
                      ),
                    ),
                  )
                else if (_articles.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      pad.left,
                      0,
                      pad.right,
                      pad.bottom,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: EduEmptyState(
                        icon: LucideIcons.searchX,
                        title: 'Artikel tidak ditemukan',
                        subtitle: hasFilter
                            ? 'Coba kata kunci atau kategori lain.'
                            : 'Belum ada artikel yang diterbitkan.',
                        actionLabel: hasFilter ? 'Reset filter' : null,
                        onAction: hasFilter ? _resetFilters : null,
                      ),
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      pad.left,
                      0,
                      pad.right,
                      _nextUrl == null ? pad.bottom : 16,
                    ),
                    sliver: buildEduResponsiveSliver<EducationArticle>(
                      items: _articles,
                      maxWidth: constraints.maxWidth - pad.horizontal,
                      itemBuilder: (article) => _ArticleCatalogCard(
                        article: article,
                        onTap: () {
                          if (widget.onSelectArticle != null) {
                            widget.onSelectArticle!(article);
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ArticleDetailPage(
                                  article: article,
                                  api: widget.api,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                  if (_nextUrl != null)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        pad.left,
                        0,
                        pad.right,
                        pad.bottom,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: OutlinedButton(
                          onPressed: _loadingMore ? null : _loadMore,
                          style: eduSecondaryButtonStyle(),
                          child: _loadingMore
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: EduColors.primaryButton,
                                  ),
                                )
                              : const Text('Muat lebih banyak'),
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      selectedColor: EduColors.primaryButton,
      backgroundColor: EduColors.surface,
      side: BorderSide(
        color: selected ? EduColors.primaryButton : EduColors.line,
      ),
      labelStyle: TextStyle(
        color: selected ? EduColors.onAccent : EduColors.text,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      shape: const StadiumBorder(),
    );
  }
}

class _ArticleCatalogCard extends StatelessWidget {
  const _ArticleCatalogCard({required this.article, required this.onTap});

  final EducationArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: EduColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EduRadii.card),
        side: const BorderSide(color: EduColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(EduRadii.inner),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: EduNetworkImage(
                    url: article.coverUrl,
                    fallbackAsset: kArticleFallbackAsset,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.categoryLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: EduColors.lime,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: EduColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      article.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: EduColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

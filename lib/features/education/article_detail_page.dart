import 'package:material_ui/material_ui.dart';

import 'education_api.dart';
import 'education_models.dart';
import 'education_theme.dart';
import 'widgets/education_widgets.dart';

class ArticleDetailPage extends StatefulWidget {
  const ArticleDetailPage({
    super.key,
    required this.article,
    required this.api,
  });

  final EducationArticle article;
  final EducationApi api;

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  late Future<EducationArticle> _detailFuture = widget.api.fetchArticleDetail(
    widget.article.slug,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: eduAppBar('Artikel'),
      body: FutureBuilder<EducationArticle>(
        future: _detailFuture,
        builder: (context, snapshot) {
          final current = snapshot.data ?? widget.article;
          final paragraphs = current.body
              .split(RegExp(r'\r?\n\s*\r?\n'))
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .toList();

          return LayoutBuilder(
            builder: (context, constraints) => ListView(
              padding: eduResponsivePadding(
                constraints.maxWidth,
                top: 12,
                bottom: 32,
                maxWidth: kEduMaxReadingWidth,
              ),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(EduRadii.card),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: EduNetworkImage(
                      url: current.coverUrl,
                      fallbackAsset: kArticleFallbackAsset,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    EduStatusBadge(label: current.categoryLabel),
                    if (current.publishedAt != null)
                      Text(
                        formatEduDate(current.publishedAt!),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: EduColors.muted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  current.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: EduColors.text,
                  ),
                ),
                if (current.summary.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: EduColors.surface,
                      borderRadius: BorderRadius.circular(EduRadii.inner),
                      border: const Border(
                        left: BorderSide(color: EduColors.lime, width: 3),
                      ),
                    ),
                    child: Text(
                      current.summary,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: EduColors.text,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (snapshot.connectionState != ConnectionState.done)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: EduColors.primaryButton,
                        semanticsLabel: 'Memuat artikel',
                      ),
                    ),
                  )
                else if (snapshot.hasError)
                  EduErrorState(
                    message: snapshot.error is EducationApiException
                        ? (snapshot.error as EducationApiException).message
                        : 'Isi artikel belum bisa dimuat.',
                    onRetry: () => setState(() {
                      _detailFuture = widget.api.fetchArticleDetail(
                        widget.article.slug,
                      );
                    }),
                  )
                else if (paragraphs.isEmpty)
                  Text(
                    current.body,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: EduColors.text,
                      height: 1.65,
                    ),
                  )
                else
                  for (int i = 0; i < paragraphs.length; i++) ...[
                    Text(
                      paragraphs[i],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: EduColors.text,
                        height: 1.68,
                      ),
                    ),
                    if (i < paragraphs.length - 1) const SizedBox(height: 14),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

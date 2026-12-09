import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../education_api.dart';
import '../education_models.dart';
import '../education_theme.dart';
import '../widgets/education_widgets.dart';

class ArticleFormPage extends StatefulWidget {
  const ArticleFormPage({
    super.key,
    required this.api,
    this.article,
    this.onPickImage,
  });

  final EducationApi api;
  final EducationArticle? article;
  final Future<PickedEducationImage?> Function()? onPickImage;

  @override
  State<ArticleFormPage> createState() => _ArticleFormPageState();
}

class _ArticleFormPageState extends State<ArticleFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _summaryController;
  late final TextEditingController _bodyController;

  late String _category;
  late bool _isPublished;
  late DateTime _publishedAt;
  PickedEducationImage? _pickedImage;
  bool _submitting = false;
  String? _serverError;

  bool get _isEditing => widget.article?.id != null;

  @override
  void initState() {
    super.initState();
    final item = widget.article;
    _titleController = TextEditingController(text: item?.title ?? '');
    _summaryController = TextEditingController(text: item?.summary ?? '');
    _bodyController = TextEditingController(text: item?.body ?? '');
    final validCat = kArticleCategories.any((c) => c.value == item?.category);
    _category = validCat ? item!.category : kArticleCategories.first.value;
    _isPublished = item?.isPublished ?? true;
    _publishedAt = item?.publishedAt?.toLocal() ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await (widget.onPickImage ?? pickEducationImage)();
    if (picked != null && mounted) {
      setState(() => _pickedImage = picked);
    }
  }

  Future<void> _pickPublishedAt() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _publishedAt,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_publishedAt),
    );
    if (!mounted) return;
    setState(() {
      _publishedAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _publishedAt.hour,
        time?.minute ?? _publishedAt.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _serverError = null;
    });
    final payload = <String, dynamic>{
      'title': _titleController.text.trim(),
      'summary': _summaryController.text.trim(),
      'body': _bodyController.text.trim(),
      'category': _category,
      'is_published': _isPublished,
      'published_at': _publishedAt.toUtc().toIso8601String(),
    };

    try {
      if (_isEditing) {
        await widget.api.updateArticle(
          widget.article!.id!,
          payload,
          image: _pickedImage,
        );
      } else {
        await widget.api.createArticle(payload, image: _pickedImage);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on EducationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _serverError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _serverError = 'Artikel belum dapat disimpan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: eduAppBar(_isEditing ? 'Ubah Artikel' : 'Tulis Artikel'),
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: eduResponsivePadding(
              constraints.maxWidth,
              top: 16,
              bottom: 32,
              maxWidth: kEduMaxReadingWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleController,
                  maxLength: 200,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Judul artikel')
                      .copyWith(counterText: ''),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Judul artikel wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _summaryController,
                  maxLength: 300,
                  maxLines: 2,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Ringkasan')
                      .copyWith(counterText: ''),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ringkasan wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: ValueKey(_category),
                  initialValue: _category,
                  isExpanded: true,
                  dropdownColor: EduColors.surface,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Kategori'),
                  items: [
                    for (final item in kArticleCategories)
                      DropdownMenuItem(
                        value: item.value,
                        child: Text(
                          item.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _bodyController,
                  maxLines: 6,
                  style: const TextStyle(color: EduColors.text),
                  decoration: eduInputDecoration('Isi artikel'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Isi artikel wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                EduImageUploadCard(
                  title: 'Gambar Pendukung Artikel',
                  helperText: 'Opsional. Format JPG/PNG/WebP maks. 5 MB (min. 800×450 px). Gambar bawaan dipakai bila kosong.',
                  fallbackAsset: kArticleFallbackAsset,
                  existingImageUrl: widget.article?.coverUrl ?? '',
                  pickedImage: _pickedImage,
                  enabled: !_submitting,
                  onPick: _pickImage,
                  onClear: () => setState(() => _pickedImage = null),
                ),
                const SizedBox(height: 14),
                Card(
                  color: EduColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(EduRadii.inner),
                    side: const BorderSide(color: EduColors.line),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: _isPublished,
                        activeThumbColor: EduColors.primaryButton,
                        title: const Text(
                          'Terbitkan artikel',
                          style: TextStyle(
                            color: EduColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Matikan untuk menyimpan sebagai draf.',
                          style: TextStyle(
                            color: EduColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        onChanged: (value) =>
                            setState(() => _isPublished = value),
                      ),
                      const Divider(color: EduColors.line, height: 1),
                      ListTile(
                        leading: const Icon(
                          LucideIcons.clock,
                          color: EduColors.lime,
                          size: 20,
                        ),
                        title: const Text(
                          'Tanggal terbit',
                          style: TextStyle(color: EduColors.text, fontSize: 14),
                        ),
                        subtitle: Text(
                          formatEduDateTime(_publishedAt),
                          style: const TextStyle(
                            color: EduColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(
                          LucideIcons.calendarClock,
                          color: EduColors.muted,
                          size: 20,
                        ),
                        onTap: _pickPublishedAt,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (_serverError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: EduColors.dangerSoft,
                      borderRadius: BorderRadius.circular(EduRadii.inner),
                      border: Border.all(
                        color: EduColors.danger.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _serverError!,
                      style: const TextStyle(
                        color: EduColors.danger,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: eduPrimaryButtonStyle(),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: EduColors.onAccent,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Simpan perubahan' : 'Simpan artikel',
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../account/account_controller.dart';
import 'submission_confirm.dart';
import 'services/submission_account_service.dart';

class SubmissionForm extends StatefulWidget {
  const SubmissionForm({super.key, this.accountController});

  final AccountController? accountController;

  @override
  State<SubmissionForm> createState() => _SubmissionFormState();
}

class _SubmissionFormState extends State<SubmissionForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedCategory;
  String? _selectedCondition;
  Uint8List? _imageBytes;
  String? _imageName;

  static const _categories = [
    'Furnitur rumah',
    'Elektronik',
    'Pakaian',
    'Lainnya',
  ];
  static const _conditions = [
    'Sangat baik',
    'Layak pakai',
    'Perlu perbaikan',
    'Rusak',
  ];

  static const Color _fieldFillColor = Color(0xFF1A251F);
  static const Color _fieldBorderColor = Color(0xFF3E4E43);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _guardInitialSession();
    });
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _imageName = picked.name;
    });
  }

  Future<void> _guardInitialSession() async {
    final controller = widget.accountController;
    if (SubmissionAccountService.isVerified(controller)) return;

    final status = await SubmissionAccountService.ensureVerified(
      context: context,
      controller: controller,
    );
    if (!mounted) return;
    if (status == SubmissionSessionStatus.notVerified ||
        status == SubmissionSessionStatus.unavailable ||
        status == SubmissionSessionStatus.cancelled) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _retrySessionAndContinue() async {
    final controller = widget.accountController;
    if (controller == null || controller.busy) return;

    final verified = await SubmissionAccountService.retrySession(
      context: context,
      controller: controller,
    );
    if (!mounted) return;

    if (verified) {
      _showSessionNotice('Sesi akun berhasil diperiksa.');
      return;
    }

    await _ensureVerifiedSession();
  }

  Future<bool> _ensureVerifiedSession() async {
    final status = await SubmissionAccountService.ensureVerified(
      context: context,
      controller: widget.accountController,
    );
    if (!mounted) return false;

    if (status == SubmissionSessionStatus.busy) {
      _showSessionNotice(
        'Sedang memeriksa atau memproses sesi akun.',
        offerRetry: false,
      );
    } else if (status == SubmissionSessionStatus.unavailable) {
      _showSessionNotice(
        'Sesi akun belum dapat diverifikasi.',
        offerRetry: true,
      );
    } else if (status == SubmissionSessionStatus.notVerified) {
      _showSessionNotice('Anda perlu masuk untuk mengajukan barang.');
    }

    return status == SubmissionSessionStatus.verified;
  }

  void _showSessionNotice(String message, {bool offerRetry = false}) {
    final controller = widget.accountController;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: offerRetry
            ? SnackBarAction(
                label: 'Periksa sesi',
                onPressed: () {
                  if (controller != null) {
                    _retrySessionAndContinue();
                  }
                },
              )
            : null,
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(BuildContext context, String hint) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: colors.onSurfaceVariant,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      filled: true,
      fillColor: _fieldFillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _fieldBorderColor, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.error, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget categoryField() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel(text: 'Kategori'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          isExpanded: true,
          dropdownColor: _fieldFillColor,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: colors.onSurface,
          ),
          style: TextStyle(color: colors.onSurface, fontSize: 14),
          decoration: _inputDecoration(context, 'Pilih kategori'),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Pilih kategori barang.'
              : null,
          items: _categories
              .map(
                (category) =>
                    DropdownMenuItem(value: category, child: Text(category)),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedCategory = value),
        ),
      ],
    );

    Widget conditionField() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel(text: 'Kondisi'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedCondition,
          isExpanded: true,
          dropdownColor: _fieldFillColor,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: colors.onSurface,
          ),
          style: TextStyle(color: colors.onSurface, fontSize: 14),
          decoration: _inputDecoration(context, 'Pilih kondisi'),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Pilih kondisi barang.'
              : null,
          items: _conditions
              .map(
                (condition) =>
                    DropdownMenuItem(value: condition, child: Text(condition)),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedCondition = value),
        ),
      ],
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Ajukan barang'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Detail barang · Langkah 1 dari 2',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _FieldLabel(text: 'Nama barang'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    maxLength: 255,
                    style: TextStyle(color: colors.onSurface, fontSize: 14),
                    decoration: _inputDecoration(
                      context,
                      'Contoh: meja belajar kayu',
                    ).copyWith(counterText: ''),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama barang tidak boleh kosong.'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final category = categoryField();
                      final condition = conditionField();
                      if (constraints.maxWidth < 380) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            category,
                            const SizedBox(height: 16),
                            condition,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: category),
                          const SizedBox(width: 14),
                          Expanded(child: condition),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.file_upload_outlined,
                            color: colors.onSurface,
                            size: 26,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Perlihatkan kondisi barang',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Foto yang jelas membantu petugas memeriksa barang.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (_imageBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.memory(
                                _imageBytes!,
                                height: 160,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton(
                              onPressed: _pickPhoto,
                              style: OutlinedButton.styleFrom(
                                backgroundColor: colors.secondaryContainer,
                                foregroundColor: colors.onSurface,
                                side: const BorderSide(
                                  color: _fieldBorderColor,
                                  width: 1,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                'Pilih foto barang',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _FieldLabel(text: 'Catatan tambahan'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    style: TextStyle(color: colors.onSurface, fontSize: 14),
                    decoration: _inputDecoration(
                      context,
                      'Kondisi, kelengkapan, atau catatan penting.',
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: () async {
                        if (_formKey.currentState?.validate() ?? false) {
                          final navigator = Navigator.of(context);
                          final verified = await _ensureVerifiedSession();
                          if (!mounted || !verified) return;
                          navigator.push(
                            MaterialPageRoute<void>(
                              builder: (_) => SubmissionConfirm(
                                itemName: _nameController.text.trim(),
                                category: _selectedCategory!,
                                condition: _selectedCondition!,
                                description: _descriptionController.text.trim(),
                                imageBytes: _imageBytes,
                                imageName: _imageName,
                                accountController: widget.accountController,
                              ),
                            ),
                          );
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Lanjutkan',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

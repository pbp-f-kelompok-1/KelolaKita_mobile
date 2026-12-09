import 'package:flutter/material.dart';

class SubmissionEditResult {
  const SubmissionEditResult({
    required this.itemName,
    required this.category,
    required this.condition,
    required this.description,
  });

  final String itemName;
  final String category;
  final String condition;
  final String description;
}

class SubmissionEdit extends StatefulWidget {
  const SubmissionEdit({
    super.key,
    required this.initialName,
    required this.initialCategory,
    required this.initialCondition,
    required this.initialDescription,
    this.onSave,
  });

  final String initialName;
  final String initialCategory;
  final String initialCondition;
  final String initialDescription;
  final ValueChanged<SubmissionEditResult>? onSave;

  @override
  State<SubmissionEdit> createState() => _SubmissionEditState();
}

class _SubmissionEditState extends State<SubmissionEdit> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late String _selectedCategory;
  late String _selectedCondition;

  static const _categories = [
    'Perabot rumah tangga',
    'Perabot',
    'Buku',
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
    _nameController = TextEditingController(text: widget.initialName);
    _descriptionController = TextEditingController(
      text: widget.initialDescription,
    );

    _selectedCategory = _categories.contains(widget.initialCategory)
        ? widget.initialCategory
        : (widget.initialCategory.trim().isNotEmpty
            ? widget.initialCategory.trim()
            : _categories.first);

    _selectedCondition = _conditions.contains(widget.initialCondition)
        ? widget.initialCondition
        : (widget.initialCondition.trim().isNotEmpty
            ? widget.initialCondition.trim()
            : _conditions[1]);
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

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final result = SubmissionEditResult(
      itemName: _nameController.text.trim(),
      category: _selectedCategory,
      condition: _selectedCondition,
      description: _descriptionController.text.trim(),
    );

    widget.onSave?.call(result);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final categoryItems = <String>{
      ..._categories,
      _selectedCategory,
    }.toList();

    final conditionItems = <String>{
      ..._conditions,
      _selectedCondition,
    }.toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // === Area Form (Scrollable) ===
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  children: [
                    // Header dengan tombol kembali bulat
                    Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.of(context).maybePop(),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: colors.secondaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_back,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ubah pengajuan',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pastikan informasi tetap akurat.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Field: Nama barang
                    const _EditFieldLabel(text: 'Nama barang'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      style: TextStyle(color: colors.onSurface, fontSize: 14),
                      decoration: _inputDecoration(
                        context,
                        'Contoh: meja belajar kayu',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama barang tidak boleh kosong.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // Field: Kategori
                    const _EditFieldLabel(text: 'Kategori'),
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
                      items: categoryItems
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
                    ),

                    const SizedBox(height: 20),

                    // Field: Kondisi
                    const _EditFieldLabel(text: 'Kondisi'),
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
                      items: conditionItems
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCondition = val);
                        }
                      },
                    ),

                    const SizedBox(height: 20),

                    // Field: Deskripsi
                    const _EditFieldLabel(text: 'Deskripsi'),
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

                    const SizedBox(height: 28),

                    // Tombol Teks: Batalkan perubahan
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onSurface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Batalkan perubahan',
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

            // === Tombol CTA Bawah ("Simpan perubahan") ===
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _handleSave,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Simpan perubahan',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditFieldLabel extends StatelessWidget {
  const _EditFieldLabel({required this.text});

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

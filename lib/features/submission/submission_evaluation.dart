import 'package:material_ui/material_ui.dart';

class EvaluationResult {
  const EvaluationResult({
    required this.kategoriPenanganan,
    required this.mitraRekomendasi,
    required this.rekomendasiPenanganan,
  });

  final String kategoriPenanganan;
  final String mitraRekomendasi;
  final String rekomendasiPenanganan;

  Map<String, dynamic> toJson() => {
    'kategori_penanganan': kategoriPenanganan,
    'mitra_rekomendasi': mitraRekomendasi,
    'rekomendasi_penanganan': rekomendasiPenanganan,
  };
}

class SubmissionEvaluation extends StatefulWidget {
  const SubmissionEvaluation({
    super.key,
    this.initialCategory = 'Reuse',
    this.initialPartnerOrLocation = '',
    this.initialNotes = '',
    this.onSaved,
  });

  final String initialCategory;
  final String initialPartnerOrLocation;
  final String initialNotes;
  final ValueChanged<EvaluationResult>? onSaved;

  @override
  State<SubmissionEvaluation> createState() => _SubmissionEvaluationState();
}

class _SubmissionEvaluationState extends State<SubmissionEvaluation> {
  late String _category;
  late final TextEditingController _partnerController;
  late final TextEditingController _notesController;

  static const _categories = {
    'Menunggu': 'Menunggu Pemeriksaan',
    'Recycle': 'Recycle (Daur Ulang)',
    'Reduce': 'Reduce (Pengurangan)',
    'Reuse': 'Reuse (Guna Ulang)',
  };

  static const Color _fieldFill = Color(0xFF1A251F);
  static const Color _fieldBorder = Color(0xFF3E4E43);

  @override
  void initState() {
    super.initState();
    _category = _categories.containsKey(widget.initialCategory)
        ? widget.initialCategory
        : 'Reuse';
    _partnerController = TextEditingController(
      text: widget.initialPartnerOrLocation,
    );
    _notesController = TextEditingController(text: widget.initialNotes);
  }

  @override
  void dispose() {
    _partnerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(BuildContext context, String hint) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
      filled: true,
      fillColor: _fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
    );
  }

  void _save() {
    final result = EvaluationResult(
      kategoriPenanganan: _category,
      mitraRekomendasi: _partnerController.text.trim(),
      rekomendasiPenanganan: _notesController.text.trim(),
    );
    widget.onSaved?.call(result);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hasil Pemeriksaan',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Kategori Penanganan',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      dropdownColor: _fieldFill,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: colors.onSurface,
                      ),
                      style: TextStyle(color: colors.onSurface, fontSize: 14),
                      decoration: _decoration(context, 'Pilih kategori'),
                      items: _categories.entries
                          .map(
                            (entry) => DropdownMenuItem(
                              value: entry.key,
                              child: Text(entry.value),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _category = v);
                      },
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Mitra Rekomendasi (Opsional)',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _partnerController,
                      style: TextStyle(color: colors.onSurface, fontSize: 14),
                      decoration: _decoration(
                        context,
                        'Nama mitra atau lokasi penyaluran',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Isi nama mitra yang direkomendasikan untuk penanganan barang.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Rekomendasi Penanganan',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notesController,
                      maxLines: 4,
                      style: TextStyle(color: colors.onSurface, fontSize: 14),
                      decoration: _decoration(
                        context,
                        'Berikan alasan atau instruksi penanganan selanjutnya...',
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              style: FilledButton.styleFrom(
                                backgroundColor: colors.secondaryContainer,
                                foregroundColor: colors.onSurface,
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                'Batal',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              onPressed: _save,
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text(
                                'Simpan Hasil',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: colors.primary,
                                foregroundColor: colors.onPrimary,
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

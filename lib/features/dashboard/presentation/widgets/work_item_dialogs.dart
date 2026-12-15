import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

class WorkItemFormValue {
  const WorkItemFormValue({
    required this.name,
    required this.volume,
    required this.unit,
    required this.unitPrice,
    required this.weightPercent,
  });

  final String name;
  final double volume;
  final String unit;
  final double unitPrice;
  final double weightPercent;
}

class ProgressUpdateValue {
  const ProgressUpdateValue({
    required this.progressPercent,
    required this.realizationAmount,
    this.note,
  });

  final double progressPercent;
  final double realizationAmount;
  final String? note;
}

/// Dialog tambah atau edit item pekerjaan RAB.
Future<WorkItemFormValue?> showWorkItemFormDialog(
  BuildContext context, {
  RabWorkItem? existing,
}) {
  return showDialog<WorkItemFormValue>(
    context: context,
    builder: (_) => _WorkItemFormDialog(existing: existing),
  );
}

/// Dialog pembaruan progres dan realisasi biaya item pekerjaan.
Future<ProgressUpdateValue?> showProgressUpdateDialog(
  BuildContext context, {
  required RabWorkItem item,
}) {
  return showDialog<ProgressUpdateValue>(
    context: context,
    builder: (_) => _ProgressUpdateDialog(item: item),
  );
}

class _WorkItemFormDialog extends StatefulWidget {
  const _WorkItemFormDialog({this.existing});

  final RabWorkItem? existing;

  @override
  State<_WorkItemFormDialog> createState() => _WorkItemFormDialogState();
}

class _WorkItemFormDialogState extends State<_WorkItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _volumeController;
  late final TextEditingController _unitController;
  late final TextEditingController _unitPriceController;
  late final TextEditingController _weightController;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _nameController = TextEditingController(text: item?.name ?? '');
    _volumeController = TextEditingController(
      text: item != null ? item.volume.toString() : '',
    );
    _unitController = TextEditingController(text: item?.unit ?? 'm²');
    _unitPriceController = TextEditingController(
      text: item != null ? item.unitPrice.round().toString() : '',
    );
    _weightController = TextEditingController(
      text: item != null ? item.weightPercent.round().toString() : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _volumeController.dispose();
    _unitController.dispose();
    _unitPriceController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dialogWidth = screenWidth - 80 < 280 ? 280.0 : screenWidth - 80;

    return AlertDialog(
      backgroundColor: AppTheme.cardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(
        isEdit ? 'Edit Item Pekerjaan' : 'Tambah Item Pekerjaan',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SizedBox(
          width: dialogWidth,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Pekerjaan',
                      hintText: 'Contoh: Pondasi Batu Kali',
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Nama pekerjaan wajib diisi.'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _volumeController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Volume',
                          ),
                          validator: (value) {
                            final parsed =
                                double.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'Volume harus > 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _unitController,
                          decoration: const InputDecoration(
                            labelText: 'Satuan',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                                  ? 'Wajib diisi'
                                  : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _unitPriceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Harga Satuan (Rp)',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'Harga satuan tidak valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Bobot Pekerjaan (%)',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0 || parsed > 100) {
                        return 'Bobot harus antara 0 - 100.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(
              WorkItemFormValue(
                name: _nameController.text.trim(),
                volume: double.parse(_volumeController.text.trim()),
                unit: _unitController.text.trim(),
                unitPrice: double.parse(_unitPriceController.text.trim()),
                weightPercent: double.parse(_weightController.text.trim()),
              ),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
          ),
          child: Text(isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}

class _ProgressUpdateDialog extends StatefulWidget {
  const _ProgressUpdateDialog({required this.item});

  final RabWorkItem item;

  @override
  State<_ProgressUpdateDialog> createState() => _ProgressUpdateDialogState();
}

class _ProgressUpdateDialogState extends State<_ProgressUpdateDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _progressController;
  late final TextEditingController _realizationController;
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _progressController = TextEditingController(
      text: widget.item.progressPercent.round().toString(),
    );
    _realizationController = TextEditingController(
      text: widget.item.realizationAmount.round().toString(),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    _realizationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dialogWidth = screenWidth - 80 < 280 ? 280.0 : screenWidth - 80;

    return AlertDialog(
      backgroundColor: AppTheme.cardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(
        'Update Progres — ${widget.item.name}',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SizedBox(
          width: dialogWidth,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _progressController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Progres Pekerjaan (%)',
                    ),
                    validator: (value) {
                      final parsed = _parseProgress(value);
                      if (parsed == null || parsed < 0 || parsed > 100) {
                        return 'Progres harus antara 0 - 100.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _realizationController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Realisasi Biaya (Rp)',
                    ),
                    validator: (value) {
                      final parsed = _parseRupiah(value);
                      if (parsed == null || parsed < 0) {
                        return 'Nominal realisasi tidak valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Contoh: Pekerjaan tahap pengecoran selesai',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(
              ProgressUpdateValue(
                progressPercent: _parseProgress(_progressController.text)!,
                realizationAmount: _parseRupiah(_realizationController.text)!,
                note: _noteController.text.trim(),
              ),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
          ),
          child: const Text('Simpan Progres'),
        ),
      ],
    );
  }

  static double? _parseProgress(String? raw) {
    final cleaned = (raw ?? '')
        .replaceAll('%', '')
        .replaceAll(',', '.')
        .trim();
    return double.tryParse(cleaned);
  }

  static double? _parseRupiah(String? raw) {
    final cleaned = (raw ?? '')
        .replaceAll(RegExp(r'rp', caseSensitive: false), '')
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .trim();
    return double.tryParse(cleaned);
  }
}

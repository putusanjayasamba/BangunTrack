import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/projects/presentation/widgets/project_info_form_card.dart';

/// Dialog tambah atau edit proyek baru pada halaman Data Proyek.
Future<ProjectFormData?> showProjectFormDialog(
  BuildContext context, {
  ProjectSummary? existing,
  String? suggestedCode,
}) {
  return showDialog<ProjectFormData>(
    context: context,
    builder: (_) => _ProjectFormDialog(
      existing: existing,
      suggestedCode: suggestedCode,
    ),
  );
}

class _ProjectFormDialog extends StatefulWidget {
  const _ProjectFormDialog({
    this.existing,
    this.suggestedCode,
  });

  final ProjectSummary? existing;
  final String? suggestedCode;

  @override
  State<_ProjectFormDialog> createState() => _ProjectFormDialogState();
}

class _ProjectFormDialogState extends State<_ProjectFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _locationController;
  late final TextEditingController _startDateController;
  late final TextEditingController _descriptionController;

  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameController = TextEditingController(text: p?.name ?? '');
    _codeController = TextEditingController(
      text: p?.code ?? widget.suggestedCode ?? '',
    );
    _locationController = TextEditingController(text: p?.location ?? '');
    _selectedDate = p?.startDate ?? DateTime.now();
    _startDateController = TextEditingController(
      text: _formatDate(_selectedDate!),
    );
    _descriptionController =
        TextEditingController(text: p?.description ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _locationController.dispose();
    _startDateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
      _startDateController.text = _formatDate(picked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    final screenWidth = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      backgroundColor: AppTheme.cardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(
        isEdit ? 'Edit Proyek' : 'Tambah Proyek Baru',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, minWidth: 0),
        child: SizedBox(
          width: screenWidth - 80 < 280 ? 280.0 : screenWidth - 80,
          child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama proyek',
                    hintText: 'Contoh: Renovasi Ruko Canggu',
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty)
                          ? 'Nama proyek wajib diisi.'
                          : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _codeController,
                  decoration: const InputDecoration(
                    labelText: 'Kode proyek',
                    hintText: 'Contoh: PRJ-002',
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty)
                          ? 'Kode proyek wajib diisi.'
                          : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi',
                    hintText: 'Contoh: Badung, Bali',
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty)
                          ? 'Lokasi wajib diisi.'
                          : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _startDateController,
                  readOnly: true,
                  onTap: _pickDate,
                  decoration: const InputDecoration(
                    labelText: 'Tanggal mulai',
                    suffixIcon: Icon(Icons.calendar_today_outlined, size: 17),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi proyek',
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
              ProjectFormData(
                name: _nameController.text.trim(),
                code: _codeController.text.trim(),
                location: _locationController.text.trim(),
                startDate: _selectedDate,
                description: _descriptionController.text.trim(),
              ),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
          ),
          child: Text(isEdit ? 'Simpan' : 'Tambah Proyek'),
        ),
      ],
    );
  }

  static String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

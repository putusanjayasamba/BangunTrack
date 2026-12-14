import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

class ProjectFormData {
  const ProjectFormData({
    required this.name,
    required this.code,
    required this.location,
    this.startDate,
    this.description,
  });

  final String name;
  final String code;
  final String location;
  final DateTime? startDate;
  final String? description;
}

/// Kartu formulir Informasi Proyek sesuai desain Figma Data Proyek.
class ProjectInfoFormCard extends StatefulWidget {
  const ProjectInfoFormCard({
    super.key,
    required this.project,
    required this.onSave,
    this.isSaving = false,
  });

  final ProjectSummary project;
  final ValueChanged<ProjectFormData> onSave;
  final bool isSaving;

  @override
  State<ProjectInfoFormCard> createState() => _ProjectInfoFormCardState();
}

class _ProjectInfoFormCardState extends State<ProjectInfoFormCard> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late final TextEditingController _codeController;
  late final TextEditingController _startDateController;
  late final TextEditingController _descriptionController;

  DateTime? _selectedStartDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _locationController = TextEditingController();
    _codeController = TextEditingController();
    _startDateController = TextEditingController();
    _descriptionController = TextEditingController();
    _syncFromProject(widget.project);
  }

  @override
  void didUpdateWidget(covariant ProjectInfoFormCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.id != widget.project.id ||
        oldWidget.project.name != widget.project.name ||
        oldWidget.project.location != widget.project.location ||
        oldWidget.project.code != widget.project.code ||
        oldWidget.project.startDate != widget.project.startDate ||
        oldWidget.project.description != widget.project.description) {
      _syncFromProject(widget.project);
    }
  }

  void _syncFromProject(ProjectSummary project) {
    _nameController.text = project.name;
    _locationController.text = project.location;
    _codeController.text = project.code;
    _selectedStartDate = project.startDate;
    _startDateController.text =
        project.startDate != null ? _formatDate(project.startDate!) : '';
    _descriptionController.text = project.description ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _codeController.dispose();
    _startDateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (widget.isSaving) return;
    final initial = _selectedStartDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedStartDate = picked;
      _startDateController.text = _formatDate(picked);
    });
  }

  void _submit() {
    if (widget.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    widget.onSave(
      ProjectFormData(
        name: _nameController.text.trim(),
        code: _codeController.text.trim(),
        location: _locationController.text.trim(),
        startDate: _selectedStartDate,
        description: _descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6E9E2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F241C),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Proyek',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final isTwoColumns = constraints.maxWidth >= 620;

                final nameField = _LabeledField(
                  label: 'Nama proyek',
                  child: TextFormField(
                    controller: _nameController,
                    enabled: !widget.isSaving,
                    decoration: _inputDecoration('Masukkan nama proyek'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Nama proyek wajib diisi.'
                            : null,
                  ),
                );

                final locationField = _LabeledField(
                  label: 'Lokasi',
                  child: TextFormField(
                    controller: _locationController,
                    enabled: !widget.isSaving,
                    decoration: _inputDecoration('Masukkan lokasi proyek'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Lokasi proyek wajib diisi.'
                            : null,
                  ),
                );

                final codeField = _LabeledField(
                  label: 'Kode proyek',
                  child: TextFormField(
                    controller: _codeController,
                    enabled: !widget.isSaving,
                    decoration: _inputDecoration('Contoh: PRJ-001'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Kode proyek wajib diisi.'
                            : null,
                  ),
                );

                final dateField = _LabeledField(
                  label: 'Tanggal mulai',
                  child: TextFormField(
                    controller: _startDateController,
                    readOnly: true,
                    enabled: !widget.isSaving,
                    onTap: _pickDate,
                    decoration: _inputDecoration('DD/MM/YYYY').copyWith(
                      suffixIcon: IconButton(
                        onPressed: widget.isSaving ? null : _pickDate,
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );

                if (isTwoColumns) {
                  return Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: nameField),
                          const SizedBox(width: 18),
                          Expanded(child: locationField),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: codeField),
                          const SizedBox(width: 18),
                          Expanded(child: dateField),
                        ],
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    nameField,
                    const SizedBox(height: 14),
                    locationField,
                    const SizedBox(height: 14),
                    codeField,
                    const SizedBox(height: 14),
                    dateField,
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            _LabeledField(
              label: 'Deskripsi proyek',
              child: TextFormField(
                controller: _descriptionController,
                enabled: !widget.isSaving,
                minLines: 3,
                maxLines: 4,
                decoration: _inputDecoration(
                  'Tuliskan ringkasan ruang lingkup pekerjaan proyek...',
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: widget.isSaving ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: widget.isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Simpan Proyek',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: AppTheme.textHint,
      ),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppTheme.borderNeutral),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppTheme.borderNeutral),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: AppTheme.primaryGreen,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppTheme.errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: AppTheme.errorColor,
          width: 1.5,
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

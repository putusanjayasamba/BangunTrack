import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

class CostTransactionFormValue {
  const CostTransactionFormValue({
    required this.workItemId,
    required this.amount,
    required this.transactionDate,
    this.description,
  });

  final String workItemId;
  final double amount;
  final DateTime transactionDate;
  final String? description;
}

/// Kartu formulir Catat Transaksi sesuai desain Figma Realisasi Biaya.
class CostTransactionFormCard extends StatefulWidget {
  const CostTransactionFormCard({
    super.key,
    required this.workItems,
    required this.onSubmit,
    this.isSaving = false,
  });

  final List<RabWorkItem> workItems;
  final Future<bool> Function(CostTransactionFormValue value) onSubmit;
  final bool isSaving;

  @override
  State<CostTransactionFormCard> createState() =>
      _CostTransactionFormCardState();
}

class _CostTransactionFormCardState extends State<CostTransactionFormCard> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedWorkItemId;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _dateController.text = _formatDate(_selectedDate);
  }

  @override
  void didUpdateWidget(covariant CostTransactionFormCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedWorkItemId != null &&
        !widget.workItems.any((item) => item.id == _selectedWorkItemId)) {
      _selectedWorkItemId = null;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _dateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (widget.isSaving) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
      _dateController.text = _formatDate(picked);
    });
  }

  Future<void> _handleSave() async {
    if (widget.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final selectedId = _selectedWorkItemId;
    if (selectedId == null) return;

    final cleanedAmount = _amountController.text.replaceAll('.', '').trim();
    final parsedAmount = double.parse(cleanedAmount);
    final saved = await widget.onSubmit(
      CostTransactionFormValue(
        workItemId: selectedId,
        amount: parsedAmount,
        transactionDate: _selectedDate,
        description: _descriptionController.text.trim(),
      ),
    );

    if (saved && mounted) {
      _formKey.currentState?.reset();
      _amountController.clear();
      _descriptionController.clear();
      setState(() {
        _selectedWorkItemId = null;
        _selectedDate = DateTime.now();
        _dateController.text = _formatDate(_selectedDate);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = widget.workItems.isNotEmpty;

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
              'Catat Transaksi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Setiap transaksi menambah realisasi biaya item dan memperbarui ringkasan proyek.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final isTwoColumns = constraints.maxWidth >= 620;

                final itemField = _LabeledField(
                  label: 'Item pekerjaan',
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedWorkItemId,
                    isExpanded: true,
                    decoration: _inputDecoration('Pilih item pekerjaan'),
                    hint: const Text(
                      'Pilih item pekerjaan',
                      style: TextStyle(fontSize: 13, color: AppTheme.textHint),
                    ),
                    items: widget.workItems
                        .map(
                          (item) => DropdownMenuItem<String>(
                            value: item.id,
                            child: Text(
                              item.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (!hasItems || widget.isSaving)
                        ? null
                        : (value) {
                            setState(() => _selectedWorkItemId = value);
                          },
                    validator: (value) => (value == null || value.isEmpty)
                        ? 'Pilih item pekerjaan terlebih dahulu.'
                        : null,
                  ),
                );

                final nominalField = _LabeledField(
                  label: 'Nominal (Rp)',
                  child: TextFormField(
                    controller: _amountController,
                    enabled: hasItems && !widget.isSaving,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Masukkan nominal biaya'),
                    validator: (value) {
                      final cleaned = (value ?? '').replaceAll('.', '').trim();
                      final parsed = double.tryParse(cleaned);
                      if (parsed == null || parsed <= 0) {
                        return 'Nominal harus lebih dari 0.';
                      }
                      return null;
                    },
                  ),
                );

                final dateField = _LabeledField(
                  label: 'Tanggal transaksi',
                  child: TextFormField(
                    controller: _dateController,
                    readOnly: true,
                    enabled: hasItems && !widget.isSaving,
                    onTap: _pickDate,
                    decoration: _inputDecoration('DD/MM/YYYY').copyWith(
                      suffixIcon: IconButton(
                        onPressed:
                            (hasItems && !widget.isSaving) ? _pickDate : null,
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );

                final descriptionField = _LabeledField(
                  label: 'Keterangan',
                  child: TextFormField(
                    controller: _descriptionController,
                    enabled: hasItems && !widget.isSaving,
                    decoration: _inputDecoration('Contoh: Pembelian material'),
                  ),
                );

                if (isTwoColumns) {
                  return Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: itemField),
                          const SizedBox(width: 18),
                          Expanded(child: nominalField),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: dateField),
                          const SizedBox(width: 18),
                          Expanded(child: descriptionField),
                        ],
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    itemField,
                    const SizedBox(height: 14),
                    nominalField,
                    const SizedBox(height: 14),
                    dateField,
                    const SizedBox(height: 14),
                    descriptionField,
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: (!hasItems || widget.isSaving) ? null : _handleSave,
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
                        'Simpan Transaksi',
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

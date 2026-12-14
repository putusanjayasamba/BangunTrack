import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/core/utils/currency_formatter.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Seksi Daftar Pekerjaan RAB yang responsif (tabel di Web/lebar, kartu di Android/sempit).
class RabWorkItemsSection extends StatelessWidget {
  const RabWorkItemsSection({
    super.key,
    required this.items,
    required this.onEdit,
    required this.onUpdateProgress,
    required this.onShowPhotos,
    required this.onDelete,
  });

  final List<RabWorkItem> items;
  final ValueChanged<RabWorkItem> onEdit;
  final ValueChanged<RabWorkItem> onUpdateProgress;
  final ValueChanged<RabWorkItem> onShowPhotos;
  final ValueChanged<RabWorkItem> onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar Pekerjaan RAB',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Rincian anggaran, progres, dan realisasi biaya per item.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 22),
              child: Text(
                'Belum ada item pekerjaan RAB. Tekan "+ Tambah Item" untuk mulai mencatat anggaran.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 860) {
                  return _DesktopRabTable(
                    items: items,
                    onEdit: onEdit,
                    onUpdateProgress: onUpdateProgress,
                    onShowPhotos: onShowPhotos,
                    onDelete: onDelete,
                  );
                }
                return _MobileRabList(
                  items: items,
                  onEdit: onEdit,
                  onUpdateProgress: onUpdateProgress,
                  onShowPhotos: onShowPhotos,
                  onDelete: onDelete,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DesktopRabTable extends StatelessWidget {
  const _DesktopRabTable({
    required this.items,
    required this.onEdit,
    required this.onUpdateProgress,
    required this.onShowPhotos,
    required this.onDelete,
  });

  final List<RabWorkItem> items;
  final ValueChanged<RabWorkItem> onEdit;
  final ValueChanged<RabWorkItem> onUpdateProgress;
  final ValueChanged<RabWorkItem> onShowPhotos;
  final ValueChanged<RabWorkItem> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: const Color(0xFFF7F8F5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: const Row(
            children: [
              Expanded(flex: 15, child: _TableHeaderText('Pekerjaan')),
              Expanded(flex: 10, child: _TableHeaderText('Volume')),
              Expanded(flex: 13, child: _TableHeaderText('Harga Satuan')),
              Expanded(flex: 14, child: _TableHeaderText('Nilai RAB')),
              Expanded(flex: 8, child: _TableHeaderText('Bobot')),
              Expanded(flex: 8, child: _TableHeaderText('Progres')),
              Expanded(flex: 14, child: _TableHeaderText('Realisasi')),
              Expanded(flex: 26, child: _TableHeaderText('Aksi')),
            ],
          ),
        ),
        ...items.asMap().entries.map((entry) {
          final isLast = entry.key == items.length - 1;
          final item = entry.value;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : const Border(
                      bottom: BorderSide(color: Color(0xFFEEF0EB)),
                    ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 15,
                  child: Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 10,
                  child: _CellText(
                    '${CurrencyFormatter.formatQuantity(item.volume)} ${item.unit}',
                  ),
                ),
                Expanded(
                  flex: 13,
                  child: _CellText(
                    CurrencyFormatter.formatIdr(item.unitPrice),
                  ),
                ),
                Expanded(
                  flex: 14,
                  child: _CellText(
                    CurrencyFormatter.formatIdr(item.rabValue),
                  ),
                ),
                Expanded(
                  flex: 8,
                  child: _CellText('${item.weightPercent.round()}%'),
                ),
                Expanded(
                  flex: 8,
                  child: _CellText('${item.progressPercent.round()}%'),
                ),
                Expanded(
                  flex: 14,
                  child: Text(
                    CurrencyFormatter.formatIdr(item.realizationAmount),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          item.isOverBudget ? FontWeight.w600 : FontWeight.w400,
                      color: item.isOverBudget
                          ? const Color(0xFFC2410C)
                          : AppTheme.textPrimary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 26,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TableActionPill(
                        label: 'Edit',
                        onTap: () => onEdit(item),
                      ),
                      _TableActionPill(
                        label: 'Update Progres',
                        onTap: () => onUpdateProgress(item),
                      ),
                      _TableActionPill(
                        label: 'Foto (${item.photoCount})',
                        onTap: () => onShowPhotos(item),
                      ),
                      TextButton(
                        onPressed: () => onDelete(item),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.errorColor,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Hapus',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _MobileRabList extends StatelessWidget {
  const _MobileRabList({
    required this.items,
    required this.onEdit,
    required this.onUpdateProgress,
    required this.onShowPhotos,
    required this.onDelete,
  });

  final List<RabWorkItem> items;
  final ValueChanged<RabWorkItem> onEdit;
  final ValueChanged<RabWorkItem> onUpdateProgress;
  final ValueChanged<RabWorkItem> onShowPhotos;
  final ValueChanged<RabWorkItem> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items.asMap().entries.map((entry) {
        final isLast = entry.key == items.length - 1;
        final item = entry.value;
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            border: Border(
              top: const BorderSide(color: Color(0xFFEEF0EB)),
              bottom: isLast
                  ? BorderSide.none
                  : const BorderSide(color: Color(0xFFEEF0EB)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${item.progressPercent.round()}%',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _MobileMetric(
                    label: 'Volume',
                    value:
                        '${CurrencyFormatter.formatQuantity(item.volume)} ${item.unit}',
                  ),
                  _MobileMetric(
                    label: 'Harga Satuan',
                    value: CurrencyFormatter.formatIdr(item.unitPrice),
                  ),
                  _MobileMetric(
                    label: 'Nilai RAB',
                    value: CurrencyFormatter.formatIdr(item.rabValue),
                  ),
                  _MobileMetric(
                    label: 'Bobot',
                    value: '${item.weightPercent.round()}%',
                  ),
                  _MobileMetric(
                    label: 'Realisasi',
                    value: CurrencyFormatter.formatIdr(item.realizationAmount),
                    highlightWarning: item.isOverBudget,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _TableActionPill(
                    label: 'Edit',
                    onTap: () => onEdit(item),
                  ),
                  _TableActionPill(
                    label: 'Update Progres',
                    onTap: () => onUpdateProgress(item),
                  ),
                  _TableActionPill(
                    label: 'Foto (${item.photoCount})',
                    onTap: () => onShowPhotos(item),
                  ),
                  TextButton(
                    onPressed: () => onDelete(item),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.errorColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Hapus',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _MobileMetric extends StatelessWidget {
  const _MobileMetric({
    required this.label,
    required this.value,
    this.highlightWarning = false,
  });

  final String label;
  final String value;
  final bool highlightWarning;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 136,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: highlightWarning
                  ? const Color(0xFFC2410C)
                  : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeaderText extends StatelessWidget {
  const _TableHeaderText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppTheme.textSecondary,
      ),
    );
  }
}

class _CellText extends StatelessWidget {
  const _CellText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        color: AppTheme.textPrimary,
      ),
    );
  }
}

class _TableActionPill extends StatelessWidget {
  const _TableActionPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEEF2EC),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

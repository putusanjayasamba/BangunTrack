import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/core/utils/currency_formatter.dart';
import 'package:progres_proyek_rab/models/dashboard_models.dart';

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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7EBE4)),
        boxShadow: AppTheme.softShadow,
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
                  child: _CellText(_formatWeight(item.weightPercent)),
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
        final progress = (item.progressPercent / 100).clamp(0.0, 1.0);
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF5F1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${item.progressPercent.round()}%',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE8ECE6),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final metricWidth = constraints.maxWidth >= 640
                      ? (constraints.maxWidth - 48) / 4
                      : (constraints.maxWidth - 16) / 2;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _MobileMetric(
                            width: metricWidth,
                            label: 'Volume',
                            value:
                                '${CurrencyFormatter.formatQuantity(item.volume)} ${item.unit}',
                          ),
                          _MobileMetric(
                            width: metricWidth,
                            label: 'Harga Satuan',
                            value: CurrencyFormatter.formatIdr(item.unitPrice),
                          ),
                          _MobileMetric(
                            width: metricWidth,
                            label: 'Nilai RAB',
                            value: CurrencyFormatter.formatIdr(item.rabValue),
                          ),
                          _MobileMetric(
                            width: metricWidth,
                            label: 'Realisasi',
                            value: CurrencyFormatter.formatIdr(
                              item.realizationAmount,
                            ),
                            highlightWarning: item.isOverBudget,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _MobileMetric(
                        width: metricWidth,
                        label: 'Bobot Pekerjaan',
                        value: _formatWeight(item.weightPercent),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MobileActionButton(
                      icon: Icons.edit_outlined,
                      label: 'Edit',
                      onTap: () => onEdit(item),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MobileActionButton(
                      icon: Icons.trending_up_rounded,
                      label: 'Progres',
                      onTap: () => onUpdateProgress(item),
                      primary: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MobileActionButton(
                      icon: Icons.photo_camera_outlined,
                      label: 'Foto (${item.photoCount})',
                      onTap: () => onShowPhotos(item),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 42,
                    child: TextButton.icon(
                      onPressed: () => onDelete(item),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.errorColor,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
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

class _MobileActionButton extends StatelessWidget {
  const _MobileActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final bg = primary ? AppTheme.primaryGreen : const Color(0xFFF1F5F1);
    final fg = primary ? Colors.white : AppTheme.textPrimary;
    return SizedBox(
      height: 42,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg),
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

class _MobileMetric extends StatelessWidget {
  const _MobileMetric({
    required this.label,
    required this.value,
    this.width = 145,
    this.highlightWarning = false,
  });

  final String label;
  final String value;
  final double width;
  final bool highlightWarning;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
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

String _formatWeight(double weightPercent) {
  if (!weightPercent.isFinite) return '0%';
  final roundedOneDecimal = (weightPercent * 10).round() / 10;
  if (roundedOneDecimal == roundedOneDecimal.roundToDouble()) {
    return '${roundedOneDecimal.round()}%';
  }
  return '${roundedOneDecimal.toStringAsFixed(1)}%';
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

import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Grid 5 kartu metrik KPI pada halaman Ringkasan Proyek.
class DashboardKpiGrid extends StatelessWidget {
  const DashboardKpiGrid({
    super.key,
    required this.snapshot,
  });

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final progressValue = snapshot.overallProgressPercent;
    final overBudgetCount = snapshot.overBudgetItems.length;

    final cards = <Widget>[
      _KpiCard(
        icon: Icons.folder_outlined,
        label: 'Jumlah Proyek',
        value: '${snapshot.projectCount}',
        subtitle: 'Proyek terdaftar',
      ),
      _KpiCard(
        icon: Icons.list_alt_rounded,
        label: 'Item Pekerjaan',
        value: '${snapshot.workItemCount}',
        subtitle: 'Item RAB aktif',
      ),
      _KpiCard(
        icon: Icons.trending_up_rounded,
        label: 'Progres',
        value: '${progressValue.round()}%',
        subtitle: 'Rata-rata berbobot',
        progressRatio: (progressValue / 100.0).clamp(0.0, 1.0),
      ),
      _KpiCard(
        icon: Icons.warning_amber_rounded,
        label: 'Peringatan Biaya',
        value: '$overBudgetCount Item',
        subtitle: overBudgetCount == 0
            ? 'Semua sesuai anggaran'
            : 'Melebihi batas progres',
        isWarning: overBudgetCount > 0,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final width = constraints.maxWidth;
        final int columns;
        if (width >= 1040) {
          columns = 4;
        } else if (width >= 520) {
          columns = 2;
        } else {
          columns = 2;
        }

        final cardWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (card) => SizedBox(
                  width: cardWidth,
                  child: card,
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    this.progressRatio,
    this.isWarning = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final double? progressRatio;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final badgeBg =
        isWarning ? const Color(0xFFFEF3EB) : const Color(0xFFEEF5F1);
    final iconColor =
        isWarning ? const Color(0xFFC2410C) : AppTheme.primaryGreen;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EBE4)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppTheme.textPrimary,
            ),
          ),
          if (progressRatio != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progressRatio,
                minHeight: 5,
                backgroundColor: const Color(0xFFE8ECE6),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.primaryGreen,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

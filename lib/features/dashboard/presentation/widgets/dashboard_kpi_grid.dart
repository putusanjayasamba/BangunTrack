import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/core/utils/currency_formatter.dart';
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
    final realizationRatio = snapshot.realizationBudgetRatioPercent;
    final overBudgetCount = snapshot.overBudgetItems.length;

    final cards = <Widget>[
      _KpiCard(
        icon: Icons.folder_outlined,
        label: 'Jumlah Proyek',
        value: '${snapshot.projectCount}',
        subtitle: 'Semua proyek dalam workspace',
      ),
      _KpiCard(
        icon: Icons.trending_up_rounded,
        label: 'Progres Proyek',
        value: '${progressValue.round()}%',
        subtitle: 'Berdasarkan bobot pekerjaan',
        progressRatio: (progressValue / 100.0).clamp(0.0, 1.0),
      ),
      _KpiCard(
        icon: Icons.calendar_view_month_outlined,
        label: 'Total Anggaran RAB',
        value: CurrencyFormatter.formatIdr(snapshot.totalRabBudget),
        subtitle: '${snapshot.workItemCount} item pekerjaan',
      ),
      _KpiCard(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Realisasi Biaya',
        value: CurrencyFormatter.formatIdr(snapshot.totalRealization),
        subtitle: '${realizationRatio.round()}% dari total anggaran',
      ),
      _KpiCard(
        icon: Icons.warning_amber_rounded,
        label: 'Peringatan Biaya',
        value: '$overBudgetCount Item',
        subtitle: overBudgetCount == 0
            ? 'Semua item sesuai anggaran progres'
            : 'Melebihi anggaran sesuai progres',
        isWarning: true,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 14.0;
        final width = constraints.maxWidth;
        final int columns;
        if (width >= 1040) {
          columns = 4;
        } else if (width >= 520) {
          columns = 2;
        } else {
          columns = 1;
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
        isWarning ? const Color(0xFFFEF3EB) : const Color(0xFFEEF3EE);
    final iconColor =
        isWarning ? const Color(0xFFC2410C) : AppTheme.primaryGreen;

    return Container(
      padding: const EdgeInsets.all(18),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 15, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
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
                minHeight: 4,
                backgroundColor: const Color(0xFFE5E7EB),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.primaryGreen,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

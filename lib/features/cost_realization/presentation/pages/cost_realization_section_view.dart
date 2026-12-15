import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/core/utils/currency_formatter.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/widgets/cost_transaction_form_card.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/widgets/cost_transaction_history_card.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/project_hero_banner.dart';

/// Konten lengkap halaman Realisasi Biaya sesuai desain Figma Make.
class CostRealizationSectionView extends StatelessWidget {
  const CostRealizationSectionView({
    super.key,
    required this.snapshot,
    required this.isMutating,
    required this.onSubmitTransaction,
  });

  final DashboardSnapshot snapshot;
  final bool isMutating;
  final Future<bool> Function(CostTransactionFormValue value)
      onSubmitTransaction;

  @override
  Widget build(BuildContext context) {
    final totalDisplayed = snapshot.costTransactions.isNotEmpty
        ? snapshot.totalTransactionAmount
        : snapshot.totalRealization;
    final isMobile = MediaQuery.sizeOf(context).width < 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isMobile)
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Realisasi Biaya',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  height: 1.15,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Catat dan pantau pengeluaran proyek.',
                style: TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
              ),
            ],
          )
        else
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MANAJEMEN KONSTRUKSI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Realisasi Biaya',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  height: 1.15,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Pantau progres pekerjaan dan penggunaan anggaran proyek.',
                style: TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
              ),
            ],
          ),
        const SizedBox(height: 20),
        if (!snapshot.hasProjects)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderNeutral),
              boxShadow: AppTheme.softShadow,
            ),
            child: const Text(
              'Belum ada proyek aktif. Tambahkan proyek terlebih dahulu '
              'sebelum mencatat realisasi biaya.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          )
        else ...[
          _TotalRealizationCard(snapshot: snapshot, totalDisplayed: totalDisplayed),
          const SizedBox(height: 16),
          ProjectHeroBanner(
            project: snapshot.activeProject,
            progressPercent: snapshot.overallProgressPercent,
          ),
          const SizedBox(height: 20),
          CostTransactionFormCard(
            workItems: snapshot.workItems,
            isSaving: isMutating,
            onSubmit: onSubmitTransaction,
          ),
          const SizedBox(height: 20),
          CostTransactionHistoryCard(
            transactions: snapshot.costTransactions,
            totalAmount: totalDisplayed,
          ),
        ],
      ],
    );
  }
}

class _TotalRealizationCard extends StatelessWidget {
  const _TotalRealizationCard({required this.snapshot, required this.totalDisplayed});
  final DashboardSnapshot snapshot;
  final double totalDisplayed;

  @override
  Widget build(BuildContext context) {
    final ratio = (snapshot.realizationBudgetRatioPercent / 100).clamp(0.0, 1.0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7EBE4)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF5F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.payments_outlined, color: AppTheme.primaryGreen),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Total Realisasi Biaya',
                    style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF5F1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('${snapshot.realizationBudgetRatioPercent.round()}%',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primaryGreen)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            CurrencyFormatter.formatIdr(totalDisplayed),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text('dari ${CurrencyFormatter.formatIdr(snapshot.totalRabBudget)} anggaran RAB',
              style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: const Color(0xFFE8ECE6),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
            ),
          ),
        ],
      ),
    );
  }
}

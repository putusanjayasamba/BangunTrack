import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
              style: TextStyle(
                fontSize: 13.5,
                color: AppTheme.textSecondary,
              ),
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
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderNeutral),
            ),
            child: const Text(
              'Belum ada proyek aktif. Tambahkan proyek terlebih dahulu '
              'sebelum mencatat realisasi biaya.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          )
        else ...[
          ProjectHeroBanner(project: snapshot.activeProject),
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

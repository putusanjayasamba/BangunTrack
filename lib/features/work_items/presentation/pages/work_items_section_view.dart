import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/progress_history_section.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/project_hero_banner.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/rab_work_items_section.dart';

/// Konten lengkap halaman Item Pekerjaan sesuai desain Figma Make.
class WorkItemsSectionView extends StatelessWidget {
  const WorkItemsSectionView({
    super.key,
    required this.snapshot,
    required this.isMutating,
    required this.onAddItem,
    required this.onEditItem,
    required this.onUpdateProgress,
    required this.onShowPhotos,
    required this.onDeleteItem,
  });

  final DashboardSnapshot snapshot;
  final bool isMutating;
  final VoidCallback onAddItem;
  final ValueChanged<RabWorkItem> onEditItem;
  final ValueChanged<RabWorkItem> onUpdateProgress;
  final ValueChanged<RabWorkItem> onShowPhotos;
  final ValueChanged<RabWorkItem> onDeleteItem;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 540;
            final isMobile = constraints.maxWidth < 900;
            final headerText = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isMobile)
                  const Text(
                    'MANAJEMEN KONSTRUKSI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                if (!isMobile) const SizedBox(height: 6),
                Text(
                  'Item Pekerjaan',
                  style: TextStyle(
                    fontSize: isMobile ? 24 : 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.15,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isMobile
                      ? 'Kelola RAB, progres, dan dokumentasi pekerjaan.'
                      : 'Pantau progres pekerjaan dan penggunaan anggaran proyek.',
                  style: const TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
                ),
              ],
            );

            final addButton = SizedBox(
              width: isNarrow ? double.infinity : null,
              height: 48,
              child: FilledButton.icon(
                onPressed: isMutating ? null : onAddItem,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Tambah Item',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            );

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [headerText, const SizedBox(height: 16), addButton],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [Expanded(child: headerText), const SizedBox(width: 16), addButton],
            );
          },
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
              'sebelum mengelola item pekerjaan RAB.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          )
        else ...[
          ProjectHeroBanner(
            project: snapshot.activeProject,
            progressPercent: snapshot.overallProgressPercent,
          ),
          const SizedBox(height: 20),
          RabWorkItemsSection(
            items: snapshot.workItems,
            onEdit: onEditItem,
            onUpdateProgress: onUpdateProgress,
            onShowPhotos: onShowPhotos,
            onDelete: onDeleteItem,
          ),
          const SizedBox(height: 20),
          ProgressHistorySection(entries: snapshot.progressHistory),
        ],
      ],
    );
  }
}

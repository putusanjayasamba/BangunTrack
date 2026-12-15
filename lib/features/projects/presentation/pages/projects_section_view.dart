import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/project_hero_banner.dart';
import 'package:progres_proyek_rab/features/projects/presentation/widgets/project_card.dart';
import 'package:progres_proyek_rab/features/projects/presentation/widgets/project_info_form_card.dart';

/// Konten lengkap halaman Data Proyek sesuai desain Figma Make.
class ProjectsSectionView extends StatelessWidget {
  const ProjectsSectionView({
    super.key,
    required this.snapshot,
    required this.isMutating,
    required this.onAddProject,
    required this.onOpenProject,
    required this.onEditProject,
    required this.onDeleteProject,
    required this.onSaveActiveProject,
  });

  final DashboardSnapshot snapshot;
  final bool isMutating;
  final VoidCallback onAddProject;
  final ValueChanged<ProjectSummary> onOpenProject;
  final ValueChanged<ProjectSummary> onEditProject;
  final ValueChanged<ProjectSummary> onDeleteProject;
  final ValueChanged<ProjectFormData> onSaveActiveProject;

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
                  isMobile ? 'Proyek' : 'Data Proyek',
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
                      ? 'Kelola proyek dan pantau progresnya.'
                      : 'Pantau progres pekerjaan dan penggunaan anggaran proyek.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            );

            final addButton = SizedBox(
              width: isNarrow ? double.infinity : null,
              height: 48,
              child: FilledButton.icon(
                onPressed: isMutating ? null : onAddProject,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Tambah Proyek',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            );

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  headerText,
                  const SizedBox(height: 16),
                  addButton,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: headerText),
                const SizedBox(width: 16),
                addButton,
              ],
            );
          },
        ),
        if (!snapshot.hasProjects) ...[
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderNeutral),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daftar Proyek (0)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Belum ada proyek di akun ini. Klik Tambah Proyek di atas untuk '
                  'membuat proyek pertama Anda.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 20),
          ProjectHeroBanner(
            project: snapshot.activeProject,
            progressPercent: snapshot.overallProgressPercent,
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'Daftar Proyek',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '(${snapshot.projects.length})',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final cardWidth = width >= 660 ? 310.0 : width;

              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: snapshot.projects.map((project) {
                  final isActive = project.id == snapshot.activeProject.id;
                  final metrics = snapshot.metricsForProject(project.id);
                  return SizedBox(
                    width: cardWidth,
                    child: ProjectCard(
                      project: project,
                      metrics: metrics,
                      isActive: isActive,
                      onOpen: () => onOpenProject(project),
                      onEdit: () => onEditProject(project),
                      onDelete: () => onDeleteProject(project),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 22),
          ProjectInfoFormCard(
            project: snapshot.activeProject,
            isSaving: isMutating,
            onSave: onSaveActiveProject,
          ),
        ],
      ],
    );
  }
}

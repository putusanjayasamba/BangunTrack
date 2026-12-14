import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/routes.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/pages/cost_realization_page.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/pages/cost_realization_section_view.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/widgets/cost_transaction_form_card.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_repository.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/providers/dashboard_controller.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/cost_overrun_banner.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/dashboard_kpi_grid.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/dashboard_sidebar.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/progress_history_section.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/project_hero_banner.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/rab_work_items_section.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/work_item_dialogs.dart';
import 'package:progres_proyek_rab/features/projects/presentation/pages/projects_page.dart';
import 'package:progres_proyek_rab/features/projects/presentation/pages/projects_section_view.dart';
import 'package:progres_proyek_rab/features/projects/presentation/widgets/project_form_dialog.dart';
import 'package:progres_proyek_rab/features/projects/presentation/widgets/project_info_form_card.dart';
import 'package:progres_proyek_rab/features/work_items/data/photo_picker_service.dart';
import 'package:progres_proyek_rab/features/work_items/presentation/pages/work_items_page.dart';
import 'package:progres_proyek_rab/features/work_items/presentation/pages/work_items_section_view.dart';
import 'package:progres_proyek_rab/features/work_items/presentation/widgets/work_item_photos_dialog.dart';
import 'package:provider/provider.dart';

/// Halaman Dashboard utama BangunTrack sesuai desain referensi Figma.
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.user,
    required this.authRepository,
    this.photoPickerService,
    this.initialSection = DashboardSection.ringkasan,
  });

  final AuthUserInfo user;
  final AuthRepository authRepository;
  final PhotoPickerService? photoPickerService;
  final DashboardSection initialSection;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  late DashboardSection _activeSection;
  bool _isSigningOut = false;

  static const double _desktopBreakpoint = 900;

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<DashboardController>();
      if (controller.snapshot == null && !controller.isLoading) {
        controller.load();
      }
    });
  }

  Future<void> _loadDashboard() {
    return context.read<DashboardController>().load();
  }

  Future<void> _handleSignOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);

    try {
      await widget.authRepository.signOut();
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      _showSnackBar(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      _showSnackBar('Gagal keluar dari akun.', isError: true);
    }
  }

  Future<void> _handleAddItem() async {
    final result = await showWorkItemFormDialog(context);
    if (result == null || !mounted) return;

    await _runMutation(
      (repository) => repository.addWorkItem(
        name: result.name,
        volume: result.volume,
        unit: result.unit,
        unitPrice: result.unitPrice,
        weightPercent: result.weightPercent,
      ),
      successMessage: 'Item "${result.name}" berhasil ditambahkan.',
    );
  }

  Future<void> _handleEditItem(RabWorkItem item) async {
    final result = await showWorkItemFormDialog(context, existing: item);
    if (result == null || !mounted) return;

    await _runMutation(
      (repository) => repository.updateWorkItem(
        id: item.id,
        name: result.name,
        volume: result.volume,
        unit: result.unit,
        unitPrice: result.unitPrice,
        weightPercent: result.weightPercent,
      ),
      successMessage: 'Item "${result.name}" berhasil diperbarui.',
    );
  }

  Future<void> _handleUpdateProgress(RabWorkItem item) async {
    final result = await showProgressUpdateDialog(context, item: item);
    if (result == null || !mounted) return;

    await _runMutation(
      (repository) => repository.updateProgressAndRealization(
        id: item.id,
        progressPercent: result.progressPercent,
        realizationAmount: result.realizationAmount,
        note: result.note,
      ),
      successMessage: 'Progres "${item.name}" berhasil disimpan.',
    );
  }

  Future<void> _handleShowPhotos(RabWorkItem item) async {
    final controller = context.read<DashboardController>();
    final updatedSnapshot = await showWorkItemPhotosDialog(
      context,
      item: item,
      dashboardRepository: controller.repository,
      photoPickerService:
          widget.photoPickerService ?? ImagePickerPhotoService(),
    );
    if (!mounted || updatedSnapshot == null) return;
    controller.updateSnapshot(updatedSnapshot);
  }

  Future<void> _handleDeleteItem(RabWorkItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text(
          'Hapus Item Pekerjaan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus item "${item.name}" dari daftar RAB?',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: AppTheme.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _runMutation(
      (repository) => repository.deleteWorkItem(item.id),
      successMessage: 'Item "${item.name}" telah dihapus.',
    );
  }

  Future<void> _handleAddProject() async {
    final snapshot = context.read<DashboardController>().snapshot;
    final nextNumber = (snapshot?.projects.length ?? 0) + 1;
    final suggestedCode = 'PRJ-${nextNumber.toString().padLeft(3, '0')}';

    final form = await showProjectFormDialog(
      context,
      suggestedCode: suggestedCode,
    );
    if (form == null || !mounted) return;

    await _runMutation(
      (repository) => repository.createProject(
        name: form.name,
        code: form.code,
        location: form.location,
        startDate: form.startDate,
        description: form.description,
      ),
      successMessage: 'Proyek "${form.name}" berhasil ditambahkan.',
    );
  }

  Future<void> _handleOpenProject(ProjectSummary project) async {
    final succeeded = await _runMutation(
      (repository) => repository.selectActiveProject(project.id),
    );
    if (!succeeded || !mounted) return;
    _selectSection(DashboardSection.ringkasan);
  }

  Future<void> _handleEditProject(ProjectSummary project) async {
    final form = await showProjectFormDialog(context, existing: project);
    if (form == null || !mounted) return;

    await _runMutation(
      (repository) => repository.updateProject(
        id: project.id,
        name: form.name,
        code: form.code,
        location: form.location,
        startDate: form.startDate,
        description: form.description,
      ),
      successMessage: 'Proyek "${form.name}" berhasil diperbarui.',
    );
  }

  Future<void> _handleSaveActiveProject(ProjectFormData form) async {
    final activeProject = context
        .read<DashboardController>()
        .snapshot
        ?.activeProject;
    if (activeProject == null) return;

    await _runMutation(
      (repository) => repository.updateProject(
        id: activeProject.id,
        name: form.name,
        code: form.code,
        location: form.location,
        startDate: form.startDate,
        description: form.description,
      ),
      successMessage: 'Informasi proyek "${form.name}" berhasil disimpan.',
    );
  }

  Future<void> _handleDeleteProject(ProjectSummary project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text(
          'Hapus Proyek',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus proyek "${project.name}"?',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: AppTheme.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _runMutation(
      (repository) => repository.deleteProject(project.id),
      successMessage: 'Proyek "${project.name}" telah dihapus.',
    );
  }

  /// Menjalankan mutasi melalui [DashboardController].
  ///
  /// Mengembalikan `true` bila berhasil. Pesan error dan status loading
  /// ditangani controller, sedangkan snackbar tetap menjadi tanggung jawab UI.
  Future<bool> _runMutation(
    Future<DashboardSnapshot> Function(DashboardRepository repository) action, {
    String? successMessage,
  }) async {
    final controller = context.read<DashboardController>();
    if (controller.isMutating) return false;

    final error = await controller.runMutation(
      () => action(controller.repository),
    );
    if (!mounted) return error == null;

    if (error != null) {
      _showSnackBar(error, isError: true);
      return false;
    }
    if (successMessage != null) {
      _showSnackBar(successMessage);
    }
    return true;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? AppTheme.errorColor
              : AppTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Widget _buildPageForSection(DashboardSection section) {
    switch (section) {
      case DashboardSection.ringkasan:
        return DashboardPage(
          user: widget.user,
          authRepository: widget.authRepository,
          photoPickerService: widget.photoPickerService,
        );
      case DashboardSection.dataProyek:
        return ProjectsPage(
          user: widget.user,
          authRepository: widget.authRepository,
          photoPickerService: widget.photoPickerService,
        );
      case DashboardSection.itemPekerjaan:
        return WorkItemsPage(
          user: widget.user,
          authRepository: widget.authRepository,
          photoPickerService: widget.photoPickerService,
        );
      case DashboardSection.realisasiBiaya:
        return CostRealizationPage(
          user: widget.user,
          authRepository: widget.authRepository,
          photoPickerService: widget.photoPickerService,
        );
    }
  }

  void _selectSection(DashboardSection section, {bool closeDrawer = false}) {
    final navigator = Navigator.of(context);
    if (closeDrawer && navigator.canPop()) {
      navigator.pop();
    }
    if (section == _activeSection) return;

    if (section == DashboardSection.ringkasan) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }

    final route = MaterialPageRoute<void>(
      settings: RouteSettings(name: AppRoutes.forSection(section)),
      builder: (_) => _buildPageForSection(section),
    );
    if (_activeSection == DashboardSection.ringkasan) {
      navigator.push(route);
    } else {
      navigator.pushReplacement(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppTheme.pageBackground,
          drawer: isDesktop
              ? null
              : Drawer(
                  width: 248,
                  backgroundColor: const Color(0xFF11211B),
                  child: DashboardSidebar(
                    activeSection: _activeSection,
                    onSelectSection: (section) =>
                        _selectSection(section, closeDrawer: true),
                    user: widget.user,
                    onSignOut: _handleSignOut,
                    isSigningOut: _isSigningOut,
                  ),
                ),
          body: Row(
            children: [
              if (isDesktop)
                DashboardSidebar(
                  activeSection: _activeSection,
                  onSelectSection: _selectSection,
                  user: widget.user,
                  onSignOut: _handleSignOut,
                  isSigningOut: _isSigningOut,
                ),
              Expanded(
                child: Column(
                  children: [
                    _TopBreadcrumbBar(
                      isDesktop: isDesktop,
                      sectionLabel: _activeSection.label,
                      onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
                      onSignOut: _handleSignOut,
                    ),
                    Expanded(
                      child: _buildBody(
                        isDesktop: isDesktop,
                        dashboard: dashboard,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required bool isDesktop,
    required DashboardController dashboard,
  }) {
    if (dashboard.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryGreen),
      );
    }

    if (dashboard.loadError != null || dashboard.snapshot == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dashboard.loadError ?? 'Data dashboard tidak tersedia.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadDashboard,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                ),
                child: const Text('Muat Ulang'),
              ),
            ],
          ),
        ),
      );
    }

    final snapshot = dashboard.snapshot!;
    final horizontalPadding = isDesktop ? 32.0 : 16.0;

    return RefreshIndicator(
      color: AppTheme.primaryGreen,
      onRefresh: _loadDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          24,
          horizontalPadding,
          32,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_activeSection == DashboardSection.ringkasan) ...[
                  _buildOverviewSection(snapshot, dashboard.isMutating),
                ] else if (_activeSection == DashboardSection.dataProyek) ...[
                  _buildProjectsSection(snapshot, dashboard.isMutating),
                ] else if (_activeSection ==
                    DashboardSection.itemPekerjaan) ...[
                  _buildWorkItemsSection(snapshot, dashboard.isMutating),
                ] else ...[
                  _buildCostRealizationSection(snapshot, dashboard.isMutating),
                ],
                const SizedBox(height: 22),
                Text(
                  snapshot.isSampleData
                      ? 'BangunTrack · Progres Proyek & RAB · Data contoh sesi aktif'
                      : 'BangunTrack · Progres Proyek & RAB',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewSection(DashboardSnapshot snapshot, bool isMutating) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeaderRow(
          eyebrow: 'MANAJEMEN KONSTRUKSI',
          title: 'Ringkasan Proyek',
          subtitle: 'Pantau progres pekerjaan dan penggunaan anggaran proyek.',
          actionButton: snapshot.hasProjects
              ? _AddItemButton(onPressed: isMutating ? null : _handleAddItem)
              : FilledButton.icon(
                  onPressed: isMutating ? null : _handleAddProject,
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text(
                    'Tambah Proyek',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                ),
        ),
        const SizedBox(height: 20),
        if (!snapshot.hasProjects) ...[
          _EmptyProjectStateCard(
            isMutating: isMutating,
            onAddProject: _handleAddProject,
          ),
          const SizedBox(height: 20),
          DashboardKpiGrid(snapshot: snapshot),
        ] else ...[
          ProjectHeroBanner(project: snapshot.activeProject),
          const SizedBox(height: 20),
          DashboardKpiGrid(snapshot: snapshot),
          if (snapshot.overBudgetItems.isNotEmpty) ...[
            const SizedBox(height: 18),
            CostOverrunBanner(
              overBudgetItems: snapshot.overBudgetItems,
              onViewTransactions: () =>
                  _selectSection(DashboardSection.realisasiBiaya),
            ),
          ],
          const SizedBox(height: 20),
          RabWorkItemsSection(
            items: snapshot.workItems,
            onEdit: _handleEditItem,
            onUpdateProgress: _handleUpdateProgress,
            onShowPhotos: _handleShowPhotos,
            onDelete: _handleDeleteItem,
          ),
          const SizedBox(height: 20),
          ProgressHistorySection(entries: snapshot.progressHistory),
        ],
      ],
    );
  }

  Widget _buildProjectsSection(DashboardSnapshot snapshot, bool isMutating) {
    return ProjectsSectionView(
      snapshot: snapshot,
      isMutating: isMutating,
      onAddProject: _handleAddProject,
      onOpenProject: _handleOpenProject,
      onEditProject: _handleEditProject,
      onDeleteProject: _handleDeleteProject,
      onSaveActiveProject: _handleSaveActiveProject,
    );
  }

  Future<bool> _handleSubmitTransaction(CostTransactionFormValue value) async {
    return _runMutation(
      (repository) => repository.addCostTransaction(
        workItemId: value.workItemId,
        amount: value.amount,
        transactionDate: value.transactionDate,
        description: value.description,
      ),
      successMessage: 'Transaksi biaya berhasil disimpan.',
    );
  }

  Widget _buildWorkItemsSection(DashboardSnapshot snapshot, bool isMutating) {
    return WorkItemsSectionView(
      snapshot: snapshot,
      isMutating: isMutating,
      onAddItem: _handleAddItem,
      onEditItem: _handleEditItem,
      onUpdateProgress: _handleUpdateProgress,
      onShowPhotos: _handleShowPhotos,
      onDeleteItem: _handleDeleteItem,
    );
  }

  Widget _buildCostRealizationSection(
    DashboardSnapshot snapshot,
    bool isMutating,
  ) {
    return CostRealizationSectionView(
      snapshot: snapshot,
      isMutating: isMutating,
      onSubmitTransaction: _handleSubmitTransaction,
    );
  }
}

class _TopBreadcrumbBar extends StatelessWidget {
  const _TopBreadcrumbBar({
    required this.isDesktop,
    required this.sectionLabel,
    required this.onOpenMenu,
    required this.onSignOut,
  });

  final bool isDesktop;
  final String sectionLabel;
  final VoidCallback onOpenMenu;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE6E9E2))),
      ),
      child: Row(
        children: [
          if (!isDesktop) ...[
            IconButton(
              tooltip: 'Buka menu',
              onPressed: onOpenMenu,
              icon: const Icon(Icons.menu_rounded, color: AppTheme.textPrimary),
            ),
            const SizedBox(width: 4),
          ],
          if (Navigator.of(context).canPop()) ...[
            IconButton(
              tooltip: 'Kembali',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 19,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
          ],
          const Text(
            'Workspace',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '/',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textHint),
            ),
          ),
          Expanded(
            child: Text(
              sectionLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          if (!isDesktop)
            IconButton(
              tooltip: 'Keluar',
              onPressed: onSignOut,
              icon: const Icon(
                Icons.logout_rounded,
                size: 19,
                color: AppTheme.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyProjectStateCard extends StatelessWidget {
  const _EmptyProjectStateCard({
    required this.isMutating,
    required this.onAddProject,
  });

  final bool isMutating;
  final VoidCallback onAddProject;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.pageBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderNeutral),
                ),
                child: const Icon(
                  Icons.folder_open_outlined,
                  color: AppTheme.primaryGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Belum ada proyek tersimpan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Buat proyek pertama Anda untuk mulai menyusun item RAB, '
                      'memantau progres, dan mencatat realisasi biaya.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: isMutating ? null : onAddProject,
            icon: const Icon(Icons.add, size: 17),
            label: const Text(
              'Tambah Proyek',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeaderRow extends StatelessWidget {
  const _SectionHeaderRow({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.actionButton,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget? actionButton;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 540;
        final textBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                height: 1.15,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        );

        if (actionButton == null) {
          return textBlock;
        }

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [textBlock, const SizedBox(height: 14), actionButton!],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: textBlock),
            const SizedBox(width: 16),
            actionButton!,
          ],
        );
      },
    );
  }
}

class _AddItemButton extends StatelessWidget {
  const _AddItemButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add, size: 17),
      label: const Text(
        'Tambah Item',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
    );
  }
}

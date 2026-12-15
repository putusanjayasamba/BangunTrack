import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/routes.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/pages/cost_realization_section_view.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/widgets/cost_transaction_form_card.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/pages/cost_realization_page.dart';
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

    final isDesktop = MediaQuery.sizeOf(context).width >= _desktopBreakpoint;
    if (!isDesktop) {
      // Mobile: bottom nav berganti section secara in-place (tanpa route bertumpuk).
      setState(() => _activeSection = section);
      return;
    }

    // Desktop mempertahankan navigasi penuh seperti sebelumnya.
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
          // Mobile: tanpa drawer/hamburger. Navigasi utama memakai bottom nav responsif.
          bottomNavigationBar: isDesktop
              ? null
              : _ResponsiveMobileBottomNav(
                  activeSection: _activeSection,
                  onSelectSection: _selectSection,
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
                      user: widget.user,
                      onSignOut: _handleSignOut,
                      isSigningOut: _isSigningOut,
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
          isDesktop ? 24 : 16,
          horizontalPadding,
          isDesktop ? 32 : 100,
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
    final isMobile = MediaQuery.sizeOf(context).width < _desktopBreakpoint;
    final displayName = (widget.user.fullName != null && widget.user.fullName!.trim().isNotEmpty)
        ? widget.user.fullName!.trim().split(RegExp(r'\s+')).first
        : widget.user.email.split('@').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isMobile) ...[
          _MobileGreetingHeader(name: displayName),
          const SizedBox(height: 18),
        ] else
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
        if (isMobile) const SizedBox.shrink() else const SizedBox(height: 20),
        if (!snapshot.hasProjects) ...[
          _EmptyProjectStateCard(
            isMutating: isMutating,
            onAddProject: _handleAddProject,
          ),
          const SizedBox(height: 16),
          _BudgetSummaryCards(snapshot: snapshot),
          const SizedBox(height: 16),
          DashboardKpiGrid(snapshot: snapshot),
        ] else ...[
          ProjectHeroBanner(
            project: snapshot.activeProject,
            progressPercent: snapshot.overallProgressPercent,
          ),
          const SizedBox(height: 16),
          _BudgetSummaryCards(snapshot: snapshot),
          const SizedBox(height: 16),
          _SectionLabel(
            title: 'Statistik Proyek',
            subtitle: 'Ringkasan kondisi proyek aktif',
          ),
          const SizedBox(height: 10),
          DashboardKpiGrid(snapshot: snapshot),
          if (snapshot.overBudgetItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            CostOverrunBanner(
              overBudgetItems: snapshot.overBudgetItems,
              onViewTransactions: () =>
                  _selectSection(DashboardSection.realisasiBiaya),
            ),
          ],
          const SizedBox(height: 20),
          _SectionLabel(
            title: 'Aktivitas Terbaru',
            subtitle: 'Perubahan progres pekerjaan terakhir',
          ),
          const SizedBox(height: 10),
          ProgressHistorySection(
            entries: snapshot.progressHistory.take(3).toList(),
            compact: isMobile,
            showTitle: false,
          ),
          const SizedBox(height: 20),
          _SectionLabel(
            title: 'Item Pekerjaan',
            subtitle: 'Akses cepat item RAB proyek aktif',
            action: TextButton(
              onPressed: () => _selectSection(DashboardSection.itemPekerjaan),
              child: const Text('Lihat semua'),
            ),
          ),
          const SizedBox(height: 10),
          RabWorkItemsSection(
            items: snapshot.workItems.take(isMobile ? 3 : snapshot.workItems.length).toList(),
            onEdit: _handleEditItem,
            onUpdateProgress: _handleUpdateProgress,
            onShowPhotos: _handleShowPhotos,
            onDelete: _handleDeleteItem,
          ),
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
    required this.user,
    required this.onSignOut,
    required this.isSigningOut,
  });

  final bool isDesktop;
  final String sectionLabel;
  final AuthUserInfo user;
  final VoidCallback onSignOut;
  final bool isSigningOut;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    // Desktop/laptop: pertahankan breadcrumb 50px yang sudah ada.
    if (isDesktop) {
      return Container(
        height: 50,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xFFE6E9E2))),
        ),
        child: Row(
          children: [
            if (canPop) ...[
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
          ],
        ),
      );
    }

    final displayName =
        (user.fullName != null && user.fullName!.trim().isNotEmpty)
            ? user.fullName!.trim()
            : user.email;
    final initials = DashboardSidebar.buildUserInitials(displayName);

    // Mobile: navbar gelap dengan logo + nama BangunTrack di kiri,
    // profil akun (popup detail akun + logout) & tombol logout di kanan.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF11211B),
        border: Border(bottom: BorderSide(color: Color(0xFF1E332B))),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (canPop) ...[
              IconButton(
                tooltip: 'Kembali',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Expanded(child: BangunTrackBrandHeader(compact: true)),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              tooltip: 'Profil akun',
              offset: const Offset(0, 44),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppTheme.borderNeutral),
              ),
              onSelected: (value) {
                if (value == 'logout') {
                  onSignOut();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'AKUN TERDAFTAR',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: AppTheme.errorColor,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Keluar',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.errorColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E342B),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF2D493D)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppTheme.brandAccent,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF11211B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: Color(0xFFC2D0CA),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 2),
            IconButton(
              tooltip: 'Keluar',
              onPressed: isSigningOut ? null : onSignOut,
              icon: isSigningOut
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFA7B8B0),
                      ),
                    )
                  : const Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: Color(0xFFC2D0CA),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponsiveMobileBottomNav extends StatelessWidget {
  const _ResponsiveMobileBottomNav({
    required this.activeSection,
    required this.onSelectSection,
  });

  final DashboardSection activeSection;
  final ValueChanged<DashboardSection> onSelectSection;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isVeryNarrow = screenWidth < 380;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE6E9E2))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isVeryNarrow ? 4 : 8,
            vertical: 6,
          ),
          child: Row(
            children: DashboardSection.values.map((section) {
              final isSelected = section == activeSection;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSelectSection(section),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 4,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isVeryNarrow ? 10 : 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryGreen.withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(
                            section.icon,
                            size: isVeryNarrow ? 20 : 22,
                            color: isSelected
                                ? AppTheme.primaryGreen
                                : AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            section.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: isVeryNarrow ? 10.5 : 11.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppTheme.primaryGreen
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ),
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

class _MobileGreetingHeader extends StatelessWidget {
  const _MobileGreetingHeader({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Selamat datang ??',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                'Halo, $name',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pantau progres dan biaya proyekmu.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF5F1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE8E1)),
          ),
          alignment: Alignment.center,
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : 'B',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.primaryGreen,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.subtitle, this.action});
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class _BudgetSummaryCards extends StatelessWidget {
  const _BudgetSummaryCards({required this.snapshot});
  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final ratio = (snapshot.realizationBudgetRatioPercent / 100).clamp(0.0, 1.0);
    return Row(
      children: [
        Expanded(
          child: _BudgetCard(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Total Anggaran RAB',
            value: _compactRupiah(snapshot.totalRabBudget),
            subtitle: '${snapshot.workItemCount} item pekerjaan',
            accent: AppTheme.primaryGreen,
            progress: 1.0,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _BudgetCard(
            icon: Icons.payments_outlined,
            label: 'Total Realisasi',
            value: _compactRupiah(snapshot.totalRealization),
            subtitle: '${snapshot.realizationBudgetRatioPercent.round()}% dari anggaran',
            accent: const Color(0xFF2E7D5B),
            progress: ratio,
          ),
        ),
      ],
    );
  }

  static String _compactRupiah(double value) {
    final s = value.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final pos = s.length - i;
      buf.write(s[i]);
      if (pos > 1 && pos % 3 == 1) buf.write('.');
    }
    return 'Rp$buf';
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
    required this.progress,
  });
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accent;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EBE4)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF5F1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppTheme.primaryGreen),
          ),
          const SizedBox(height: 12),
          Text(label,
              maxLines: 2,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.3)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: const Color(0xFFE8ECE6),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: 6),
          Text(subtitle,
              maxLines: 2,
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

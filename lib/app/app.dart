import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/routes.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/core/constants/app_constants.dart';
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/features/authentication/data/local_auth_repository.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/pages/login_page.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/pages/register_page.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/providers/auth_controller.dart';
import 'package:progres_proyek_rab/features/cost_realization/data/local_cost_repository.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/pages/cost_realization_page.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_repository.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/providers/dashboard_controller.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_dashboard_repository.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_repository.dart';
import 'package:progres_proyek_rab/features/projects/presentation/pages/projects_page.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_progress_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_work_item_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/photo_picker_service.dart';
import 'package:progres_proyek_rab/features/work_items/presentation/pages/work_items_page.dart';
import 'package:provider/provider.dart';

/// Widget akar aplikasi BangunTrack.
class BangunTrackApp extends StatefulWidget {
  const BangunTrackApp({
    super.key,
    this.authRepository,
    this.dashboardRepository,
    this.photoPickerService,
  });

  final AuthRepository? authRepository;
  final DashboardRepository? dashboardRepository;
  final PhotoPickerService? photoPickerService;

  @override
  State<BangunTrackApp> createState() => _BangunTrackAppState();
}

class _BangunTrackAppState extends State<BangunTrackApp> {
  late AuthRepository _authRepository;
  late AuthController _authController;
  late DashboardRepository _dashboardRepository;
  late DashboardController _dashboardController;

  @override
  void initState() {
    super.initState();
    _authRepository =
        widget.authRepository ??
        LocalAuthRepository(databaseService: LocalDatabaseService());
    _authController = AuthController(_authRepository)..initialize();
    _dashboardRepository =
        widget.dashboardRepository ?? _createDefaultDashboardRepository();
    _dashboardController = DashboardController(_dashboardRepository);
  }

  @override
  void didUpdateWidget(covariant BangunTrackApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authRepository != widget.authRepository) {
      _authController.dispose();
      _authRepository =
          widget.authRepository ??
          LocalAuthRepository(databaseService: LocalDatabaseService());
      _authController = AuthController(_authRepository)..initialize();
    }

    if (oldWidget.dashboardRepository != widget.dashboardRepository ||
        oldWidget.authRepository != widget.authRepository) {
      _dashboardController.dispose();
      _dashboardRepository =
          widget.dashboardRepository ?? _createDefaultDashboardRepository();
      _dashboardController = DashboardController(_dashboardRepository);
    }
  }

  /// Dashboard produksi memakai seluruh data (proyek, RAB, progres, riwayat,
  /// realisasi biaya, dan dokumentasi foto) dari SQLite lokal.
  DashboardRepository _createDefaultDashboardRepository() {
    final authRepository = _authRepository;
    if (authRepository is LocalAuthRepository) {
      String? currentUserId() =>
          _authController.user?.id ?? authRepository.currentUser?.id;

      final databaseService = authRepository.databaseService;
      final projectRepository = LocalProjectRepository(
        databaseService: databaseService,
        currentUserIdProvider: currentUserId,
      );
      final workItemRepository = LocalWorkItemRepository(
        databaseService: databaseService,
        currentUserIdProvider: currentUserId,
      );
      final progressRepository = LocalProgressRepository(
        databaseService: databaseService,
        currentUserIdProvider: currentUserId,
      );
      final costRepository = LocalCostRepository(
        databaseService: databaseService,
        currentUserIdProvider: currentUserId,
      );
      return LocalProjectDashboardRepository(
        projectRepository: projectRepository,
        workItemRepository: workItemRepository,
        progressRepository: progressRepository,
        costRepository: costRepository,
      );
    }
    // Fallback aman: tetap lokal (tanpa layanan eksternal).
    final databaseService = LocalDatabaseService();
    final projectRepository = LocalProjectRepository(
      databaseService: databaseService,
      currentUserIdProvider: () => _authController.user?.id,
    );
    return LocalProjectDashboardRepository(projectRepository: projectRepository);
  }

  @override
  void dispose() {
    _dashboardController.dispose();
    _authController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: _authController),
        ChangeNotifierProvider<DashboardController>.value(
          value: _dashboardController,
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppConstants.appName,
        theme: AppTheme.lightTheme,
        onGenerateRoute: _onGenerateRoute,
        home: Consumer<AuthController>(
          builder: (context, auth, _) {
            if (auth.status == AuthStatus.initializing) {
              return const Scaffold(
                backgroundColor: AppTheme.pageBackground,
                body: Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryGreen,
                  ),
                ),
              );
            }

            final user = auth.user ?? _authRepository.currentUser;
            if (user != null) {
              return DashboardPage(
                user: user,
                authRepository: _authRepository,
                photoPickerService: widget.photoPickerService,
              );
            }

            return LoginPage(authRepository: _authRepository);
          },
        ),
      ),
    );
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments is WorkspaceRouteArgs
        ? settings.arguments as WorkspaceRouteArgs
        : null;
    final activeUser = args?.user ?? _authController.user ?? _authRepository.currentUser;
    final authRepo = args?.authRepository ?? _authRepository;
    final picker = args?.photoPickerService ?? widget.photoPickerService;

    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => LoginPage(authRepository: authRepo),
        );
      case AppRoutes.register:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => RegisterPage(authRepository: authRepo),
        );
      case AppRoutes.dashboard:
        if (activeUser == null) return null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => DashboardPage(
            user: activeUser,
            authRepository: authRepo,
            photoPickerService: picker,
          ),
        );
      case AppRoutes.projects:
        if (activeUser == null) return null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ProjectsPage(
            user: activeUser,
            authRepository: authRepo,
            photoPickerService: picker,
          ),
        );
      case AppRoutes.workItems:
        if (activeUser == null) return null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => WorkItemsPage(
            user: activeUser,
            authRepository: authRepo,
            photoPickerService: picker,
          ),
        );
      case AppRoutes.costRealization:
        if (activeUser == null) return null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => CostRealizationPage(
            user: activeUser,
            authRepository: authRepo,
            photoPickerService: picker,
          ),
        );
      default:
        return null;
    }
  }
}

import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/models/auth_models.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/dashboard_sidebar.dart';
import 'package:progres_proyek_rab/features/work_items/data/photo_picker_service.dart';

/// Daftar nama route resmi BangunTrack untuk navigasi berbasis [Navigator].
class AppRoutes {
  const AppRoutes._();

  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String projects = '/projects';
  static const String workItems = '/work-items';
  static const String costRealization = '/cost-realization';

  static String forSection(DashboardSection section) {
    switch (section) {
      case DashboardSection.ringkasan:
        return dashboard;
      case DashboardSection.dataProyek:
        return projects;
      case DashboardSection.itemPekerjaan:
        return workItems;
      case DashboardSection.realisasiBiaya:
        return costRealization;
    }
  }
}

/// Argumen yang diteruskan saat membuka route workspace melalui named routes.
class WorkspaceRouteArgs {
  const WorkspaceRouteArgs({
    required this.user,
    required this.authRepository,
    this.photoPickerService,
  });

  final AuthUserInfo user;
  final AuthRepository authRepository;
  final PhotoPickerService? photoPickerService;
}

import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/models/auth_models.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/dashboard_sidebar.dart';
import 'package:progres_proyek_rab/features/work_items/data/photo_picker_service.dart';

/// Halaman penuh Realisasi Biaya yang dibuka melalui [Navigator].
class CostRealizationPage extends StatelessWidget {
  const CostRealizationPage({
    super.key,
    required this.user,
    required this.authRepository,
    this.photoPickerService,
  });

  final AuthUserInfo user;
  final AuthRepository authRepository;
  final PhotoPickerService? photoPickerService;

  @override
  Widget build(BuildContext context) {
    return DashboardPage(
      user: user,
      authRepository: authRepository,
      photoPickerService: photoPickerService,
      initialSection: DashboardSection.realisasiBiaya,
    );
  }
}

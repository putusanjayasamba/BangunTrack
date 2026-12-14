import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/app.dart';
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/authentication/data/local_auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Database lokal menyimpan pengguna, sesi login, dan seluruh data proyek.
  // Membuka database di bootstrap membuat sesi terakhir langsung tersedia saat
  // aplikasi dimulai, tanpa ketergantungan layanan eksternal.
  final databaseService = LocalDatabaseService();
  await databaseService.init();
  final authRepository = LocalAuthRepository(databaseService: databaseService);

  runApp(BangunTrackApp(authRepository: authRepository));
}

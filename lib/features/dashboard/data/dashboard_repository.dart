import 'dart:typed_data';

import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/rab_calculations.dart';

/// Kontrak repository untuk memuat dan memperbarui ringkasan proyek pada Dashboard.
abstract class DashboardRepository {
  Future<DashboardSnapshot> loadDashboard({String? activeProjectId});

  Future<DashboardSnapshot> selectActiveProject(String projectId);

  Future<DashboardSnapshot> createProject({
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  });

  Future<DashboardSnapshot> updateProject({
    required String id,
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  });

  Future<DashboardSnapshot> deleteProject(String id);

  Future<DashboardSnapshot> addWorkItem({
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
    required double weightPercent,
  });

  Future<DashboardSnapshot> updateWorkItem({
    required String id,
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
    required double weightPercent,
  });

  Future<DashboardSnapshot> deleteWorkItem(String id);

  Future<DashboardSnapshot> updateProgressAndRealization({
    required String id,
    required double progressPercent,
    required double realizationAmount,
    String? note,
  });

  Future<DashboardSnapshot> addCostTransaction({
    required String workItemId,
    required double amount,
    required DateTime transactionDate,
    String? description,
  });

  /// Mengambil daftar foto dokumentasi untuk satu item pekerjaan.
  Future<List<WorkItemPhotoEntry>> loadWorkItemPhotos(String workItemId);

  /// Mengunggah foto dokumentasi ke penyimpanan lokal dan menyimpan metadatanya.
  Future<DashboardSnapshot> uploadWorkItemPhoto({
    required String workItemId,
    required Uint8List bytes,
    required String fileName,
    String? description,
  });

  /// Menghapus foto dokumentasi dari penyimpanan lokal.
  Future<DashboardSnapshot> deleteWorkItemPhoto({
    required String photoId,
    required String workItemId,
  });
}

/// Snapshot contoh lokal (tanpa akun/proyek nyata) agar UI tetap informatif.
class DashboardSampleData {
  const DashboardSampleData._();

  static DashboardSnapshot createDefaultSampleSnapshot() {
    final project = ProjectSummary(
      id: 'sample-prj-001',
      code: 'PRJ-001',
      name: 'Pembangunan Rumah Tinggal',
      location: 'Denpasar, Bali',
      status: ProjectStatus.ongoing,
      description:
          'Pekerjaan struktur rumah tinggal, meliputi pondasi, dinding, dan atap.',
      startDate: DateTime(2026, 11, 12),
    );

    final items = _sampleItemsForProject(project.id);
    final transactions = _sampleTransactionsForProject();

    return DashboardSnapshot(
      projects: <ProjectSummary>[project],
      activeProject: project,
      workItems: items,
      progressHistory: const <ProgressHistoryEntry>[],
      costTransactions: transactions,
      projectMetricsById: <String, ProjectCardMetrics>{
        project.id: metricsFromItems(items),
      },
      isSampleData: true,
    );
  }

  static List<CostTransactionEntry> _sampleTransactionsForProject() {
    return <CostTransactionEntry>[
      CostTransactionEntry(
        id: 'sample-tx-1',
        workItemId: 'sample-item-2',
        workItemName: 'Dinding',
        amount: 18000000,
        transactionDate: DateTime(2026, 12, 11),
        description: 'Saldo awal (data contoh)',
      ),
      CostTransactionEntry(
        id: 'sample-tx-2',
        workItemId: 'sample-item-1',
        workItemName: 'Pondasi',
        amount: 47000000,
        transactionDate: DateTime(2026, 12, 11),
        description: 'Saldo awal (data contoh)',
      ),
    ];
  }

  static List<RabWorkItem> _sampleItemsForProject(String projectId) {
    return <RabWorkItem>[
      RabWorkItem(
        id: 'sample-item-1',
        projectId: projectId,
        name: 'Pondasi',
        volume: 50,
        unit: 'm?',
        unitPrice: 1000000,
        weightPercent: 50,
        progressPercent: 100,
        realizationAmount: 47000000,
      ),
      RabWorkItem(
        id: 'sample-item-2',
        projectId: projectId,
        name: 'Dinding',
        volume: 200,
        unit: 'm?',
        unitPrice: 150000,
        weightPercent: 30,
        progressPercent: 50,
        realizationAmount: 18000000,
      ),
      RabWorkItem(
        id: 'sample-item-3',
        projectId: projectId,
        name: 'Atap',
        volume: 100,
        unit: 'm?',
        unitPrice: 200000,
        weightPercent: 20,
        progressPercent: 0,
        realizationAmount: 0,
      ),
    ];
  }
}

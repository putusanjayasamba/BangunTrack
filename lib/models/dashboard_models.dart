import 'dart:typed_data';

import 'package:progres_proyek_rab/features/cost_realization/domain/cost_rules.dart';

/// Status proyek konstruksi pada BangunTrack.
enum ProjectStatus {
  ongoing('SEDANG BERJALAN'),
  completed('SELESAI'),
  planned('PERENCANAAN');

  const ProjectStatus(this.label);
  final String label;

  static ProjectStatus fromRaw(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'completed':
      case 'selesai':
        return ProjectStatus.completed;
      case 'planned':
      case 'perencanaan':
        return ProjectStatus.planned;
      default:
        return ProjectStatus.ongoing;
    }
  }
}

/// Ringkasan data proyek konstruksi (tabel `projects`).
class ProjectSummary {
  const ProjectSummary({
    required this.id,
    required this.code,
    required this.name,
    required this.location,
    required this.status,
    this.ownerId,
    this.description,
    this.startDate,
  });

  final String id;
  final String code;
  final String name;
  final String location;
  final ProjectStatus status;
  final String? ownerId;
  final String? description;
  final DateTime? startDate;

  ProjectSummary copyWith({
    String? id,
    String? code,
    String? name,
    String? location,
    ProjectStatus? status,
    String? ownerId,
    String? description,
    DateTime? startDate,
  }) {
    return ProjectSummary(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      location: location ?? this.location,
      status: status ?? this.status,
      ownerId: ownerId ?? this.ownerId,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
    );
  }

  factory ProjectSummary.fromMap(Map<String, dynamic> map) {
    return ProjectSummary(
      id: (map['id'] ?? '').toString(),
      code: (map['code'] ?? 'PRJ-001').toString(),
      name: (map['name'] ?? 'Proyek Tanpa Nama').toString(),
      location: (map['location'] ?? 'Indonesia').toString(),
      status: ProjectStatus.fromRaw(map['status']?.toString()),
      ownerId: map['owner_id']?.toString(),
      description: map['description']?.toString(),
      startDate: DateTime.tryParse(map['start_date']?.toString() ?? ''),
    );
  }

  /// Serialisasi ke kolom tabel `projects` (SQLite).
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'owner_id': ownerId,
      'code': code,
      'name': name,
      'location': location,
      'status': status.name,
      'description': description,
      'start_date': _toIsoDate(startDate),
    };
  }
}

/// Item pekerjaan pada Rencana Anggaran Biaya (RAB).
class RabWorkItem {
  const RabWorkItem({
    required this.id,
    required this.projectId,
    required this.name,
    required this.volume,
    required this.unit,
    required this.unitPrice,
    required this.weightPercent,
    required this.progressPercent,
    required this.realizationAmount,
    this.photoCount = 0,
  });

  final String id;
  final String projectId;
  final String name;
  final double volume;
  final String unit;
  final double unitPrice;
  final double weightPercent;
  final double progressPercent;
  final double realizationAmount;
  final int photoCount;

  double get rabValue => volume * unitPrice;

  double get progressBudgetLimit => CostRules.progressBudgetLimit(
    rabValue: rabValue,
    progressPercent: progressPercent,
  );

  bool get isOverBudget => CostRules.isOverBudget(
    realizationAmount: realizationAmount,
    rabValue: rabValue,
    progressPercent: progressPercent,
  );

  double get overBudgetAmount => CostRules.overBudgetAmount(
    realizationAmount: realizationAmount,
    rabValue: rabValue,
    progressPercent: progressPercent,
  );

  RabWorkItem copyWith({
    String? id,
    String? projectId,
    String? name,
    double? volume,
    String? unit,
    double? unitPrice,
    double? weightPercent,
    double? progressPercent,
    double? realizationAmount,
    int? photoCount,
  }) {
    return RabWorkItem(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      name: name ?? this.name,
      volume: volume ?? this.volume,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      weightPercent: weightPercent ?? this.weightPercent,
      progressPercent: progressPercent ?? this.progressPercent,
      realizationAmount: realizationAmount ?? this.realizationAmount,
      photoCount: photoCount ?? this.photoCount,
    );
  }

  factory RabWorkItem.fromMap(
    Map<String, dynamic> map, {
    double weightPercent = 0,
    double realizationAmount = 0,
    int photoCount = 0,
  }) {
    return RabWorkItem(
      id: (map['id'] ?? '').toString(),
      projectId: (map['project_id'] ?? '').toString(),
      name: (map['name'] ?? 'Item Pekerjaan').toString(),
      volume: _toDouble(map['volume']),
      unit: (map['unit'] ?? 'unit').toString(),
      unitPrice: _toDouble(map['unit_price']),
      weightPercent: weightPercent,
      progressPercent: _toDouble(map['progress']),
      realizationAmount: realizationAmount,
      photoCount: photoCount,
    );
  }

  /// Serialisasi kolom dasar tabel `work_items`.
  ///
  /// `weightPercent`, `realizationAmount`, dan `photoCount` adalah nilai
  /// turunan (dihitung dari RAB/ledger/foto), sehingga tidak disimpan di
  /// tabel ini.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'project_id': projectId,
      'name': name,
      'volume': volume,
      'unit': unit,
      'unit_price': unitPrice,
      'progress': progressPercent,
    };
  }
}

/// Catatan transaksi realisasi biaya (tabel `cost_transactions`).
class CostTransactionEntry {
  const CostTransactionEntry({
    required this.id,
    required this.workItemId,
    required this.workItemName,
    required this.amount,
    required this.transactionDate,
    this.description,
    this.createdAt,
  });

  final String id;
  final String workItemId;
  final String workItemName;
  final double amount;
  final DateTime transactionDate;
  final String? description;
  final DateTime? createdAt;

  String get formattedDate {
    final year = transactionDate.year.toString().padLeft(4, '0');
    final month = transactionDate.month.toString().padLeft(2, '0');
    final day = transactionDate.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  factory CostTransactionEntry.fromMap(
    Map<String, dynamic> map, {
    String? workItemName,
  }) {
    final rawDate = map['transaction_date']?.toString();
    final rawCreated = map['created_at']?.toString();
    return CostTransactionEntry(
      id: (map['id'] ?? '').toString(),
      workItemId: (map['work_item_id'] ?? '').toString(),
      workItemName: workItemName ?? 'Item Pekerjaan',
      amount: _toDouble(map['amount']),
      transactionDate:
          DateTime.tryParse(rawDate ?? '') ??
          DateTime.tryParse(rawCreated ?? '') ??
          DateTime.now(),
      description: map['description']?.toString(),
      createdAt: DateTime.tryParse(rawCreated ?? ''),
    );
  }

  /// Serialisasi kolom tabel `cost_transactions`.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'work_item_id': workItemId,
      'amount': amount,
      'description': description,
      'transaction_date': formattedDate,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

/// Metadata foto dokumentasi pekerjaan (tabel `work_item_photos`).
class WorkItemPhotoEntry {
  const WorkItemPhotoEntry({
    required this.id,
    required this.workItemId,
    required this.storagePath,
    required this.createdAt,
    this.description,
    this.imageUrl,
    this.imageBytes,
    this.fileName,
  });

  final String id;
  final String workItemId;
  final String storagePath;
  final DateTime createdAt;
  final String? description;
  final String? imageUrl;

  /// Isi biner foto untuk penyimpanan lokal SQLite (kolom `image_bytes`).
  final Uint8List? imageBytes;

  /// Nama file lokal (kolom `file_name`). Bila null, diturunkan dari
  /// [storagePath].
  final String? fileName;

  String get resolvedFileName => (fileName == null || fileName!.trim().isEmpty)
      ? _baseName(storagePath)
      : fileName!.trim();

  factory WorkItemPhotoEntry.fromMap(
    Map<String, dynamic> map, {
    String? imageUrl,
    Uint8List? imageBytes,
  }) {
    final rawBytes = imageBytes ?? map['image_bytes'];
    return WorkItemPhotoEntry(
      id: (map['id'] ?? '').toString(),
      workItemId: (map['work_item_id'] ?? '').toString(),
      storagePath: (map['storage_path'] ?? map['file_name'] ?? '').toString(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      description: map['description']?.toString(),
      imageUrl: imageUrl,
      imageBytes: rawBytes is Uint8List
          ? rawBytes
          : (rawBytes is List<int> ? Uint8List.fromList(rawBytes) : null),
      fileName: map['file_name']?.toString(),
    );
  }

  /// Serialisasi kolom tabel lokal `work_item_photos`.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'work_item_id': workItemId,
      'file_name': resolvedFileName,
      'image_bytes': imageBytes,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// Catatan riwayat perubahan progres pekerjaan (tabel `progress_history`).
class ProgressHistoryEntry {
  const ProgressHistoryEntry({
    required this.id,
    required this.workItemId,
    required this.workItemName,
    required this.previousProgress,
    required this.newProgress,
    required this.updatedAt,
    this.previousRealization,
    this.newRealization,
    this.note,
  });

  final String id;
  final String workItemId;
  final String workItemName;
  final double previousProgress;
  final double newProgress;
  final double? previousRealization;
  final double? newRealization;
  final DateTime updatedAt;
  final String? note;

  factory ProgressHistoryEntry.fromMap(
    Map<String, dynamic> map, {
    String? workItemName,
  }) {
    return ProgressHistoryEntry(
      id: (map['id'] ?? '').toString(),
      workItemId: (map['work_item_id'] ?? '').toString(),
      workItemName:
          workItemName ??
          (map['work_item_name'] ?? 'Item Pekerjaan').toString(),
      previousProgress: _toDouble(map['old_progress']),
      newProgress: _toDouble(map['new_progress']),
      updatedAt:
          DateTime.tryParse(map['changed_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  /// Serialisasi kolom tabel `progress_history`.
  ///
  /// `workItemName`, `note`, `previousRealization`, dan `newRealization`
  /// adalah informasi tampilan, bukan kolom tabel riwayat progres.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'work_item_id': workItemId,
      'old_progress': previousProgress,
      'new_progress': newProgress,
      'changed_at': updatedAt.toIso8601String(),
    };
  }
}

/// Ringkasan metrik per proyek untuk tampilan Daftar Proyek.
class ProjectCardMetrics {
  const ProjectCardMetrics({
    required this.progressPercent,
    required this.itemCount,
  });

  final double progressPercent;
  final int itemCount;
}

/// Kumpulan state dan metrik ringkasan untuk halaman Dashboard.
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.projects,
    required this.activeProject,
    required this.workItems,
    required this.progressHistory,
    this.costTransactions = const [],
    this.projectMetricsById = const {},
    this.isSampleData = false,
  });

  final List<ProjectSummary> projects;
  final ProjectSummary activeProject;
  final List<RabWorkItem> workItems;
  final List<ProgressHistoryEntry> progressHistory;
  final List<CostTransactionEntry> costTransactions;
  final Map<String, ProjectCardMetrics> projectMetricsById;
  final bool isSampleData;

  bool get hasProjects => projects.isNotEmpty;

  /// Snapshot kosong untuk pengguna baru yang belum memiliki proyek di SQLite.
  factory DashboardSnapshot.empty() {
    return const DashboardSnapshot(
      projects: <ProjectSummary>[],
      activeProject: ProjectSummary(
        id: '',
        code: '-',
        name: 'Belum ada proyek',
        location: '-',
        status: ProjectStatus.planned,
      ),
      workItems: <RabWorkItem>[],
      progressHistory: <ProgressHistoryEntry>[],
      costTransactions: <CostTransactionEntry>[],
      projectMetricsById: <String, ProjectCardMetrics>{},
      isSampleData: false,
    );
  }

  double get totalTransactionAmount =>
      costTransactions.fold<double>(0, (sum, tx) => sum + tx.amount);

  ProjectCardMetrics metricsForProject(String projectId) {
    if (projectId == activeProject.id) {
      return ProjectCardMetrics(
        progressPercent: overallProgressPercent,
        itemCount: workItems.length,
      );
    }
    return projectMetricsById[projectId] ??
        const ProjectCardMetrics(progressPercent: 0, itemCount: 0);
  }

  int get projectCount => projects.length;

  int get workItemCount => workItems.length;

  double get totalRabBudget =>
      workItems.fold<double>(0, (sum, item) => sum + item.rabValue);

  double get totalRealization =>
      workItems.fold<double>(0, (sum, item) => sum + item.realizationAmount);

  double get overallProgressPercent {
    if (workItems.isEmpty) return 0;
    final totalWeight = workItems.fold<double>(
      0,
      (sum, item) => sum + item.weightPercent,
    );
    if (totalWeight <= 0) {
      final sumProgress = workItems.fold<double>(
        0,
        (sum, item) => sum + item.progressPercent,
      );
      return (sumProgress / workItems.length).clamp(0, 100);
    }
    final weighted = workItems.fold<double>(
      0,
      (sum, item) => sum + (item.weightPercent * item.progressPercent),
    );
    return (weighted / totalWeight).clamp(0, 100);
  }

  double get realizationBudgetRatioPercent {
    final total = totalRabBudget;
    if (total <= 0) return 0;
    return (totalRealization / total) * 100;
  }

  List<RabWorkItem> get overBudgetItems =>
      workItems.where((item) => item.isOverBudget).toList(growable: false);

  DashboardSnapshot copyWith({
    List<ProjectSummary>? projects,
    ProjectSummary? activeProject,
    List<RabWorkItem>? workItems,
    List<ProgressHistoryEntry>? progressHistory,
    List<CostTransactionEntry>? costTransactions,
    Map<String, ProjectCardMetrics>? projectMetricsById,
    bool? isSampleData,
  }) {
    return DashboardSnapshot(
      projects: projects ?? this.projects,
      activeProject: activeProject ?? this.activeProject,
      workItems: workItems ?? this.workItems,
      progressHistory: progressHistory ?? this.progressHistory,
      costTransactions: costTransactions ?? this.costTransactions,
      projectMetricsById: projectMetricsById ?? this.projectMetricsById,
      isSampleData: isSampleData ?? this.isSampleData,
    );
  }
}

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String? _toIsoDate(DateTime? value) =>
    value?.toIso8601String().split('T').first;

String _baseName(String path) {
  final normalized = path.replaceAll('\\', '/');
  final segments = normalized.split('/');
  for (final segment in segments.reversed) {
    if (segment.trim().isNotEmpty) return segment;
  }
  return 'foto_progres.jpg';
}

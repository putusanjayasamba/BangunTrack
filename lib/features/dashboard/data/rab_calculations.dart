import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Menghitung bobot persentase setiap item RAB berdasarkan nilai item.
///
/// Nilai item selalu diturunkan dari `volume × harga satuan`, sehingga bobot
/// tidak pernah disimpan sebagai data terpisah dan tidak bisa menjadi tidak
/// konsisten terhadap nilai RAB.
List<RabWorkItem> withComputedWeights(List<RabWorkItem> items) {
  final totalRab = items.fold<double>(0, (sum, item) => sum + item.rabValue);
  if (totalRab <= 0) {
    return items.map((item) => item.copyWith(weightPercent: 0)).toList();
  }
  return items
      .map(
        (item) =>
            item.copyWith(weightPercent: (item.rabValue / totalRab) * 100),
      )
      .toList();
}

/// Menghitung progres proyek dari daftar item yang sudah memiliki bobot.
ProjectCardMetrics metricsFromItems(List<RabWorkItem> items) {
  if (items.isEmpty) {
    return const ProjectCardMetrics(progressPercent: 0, itemCount: 0);
  }
  final totalWeight = items.fold<double>(
    0,
    (sum, item) => sum + item.weightPercent,
  );
  final progress = totalWeight <= 0
      ? items.fold<double>(0, (sum, item) => sum + item.progressPercent) /
            items.length
      : items.fold<double>(
              0,
              (sum, item) => sum + (item.weightPercent * item.progressPercent),
            ) /
            totalWeight;

  return ProjectCardMetrics(
    progressPercent: progress.clamp(0, 100),
    itemCount: items.length,
  );
}

/// Mengelompokkan item berdasarkan proyek lalu menghitung metrik setiap kartu.
Map<String, ProjectCardMetrics> computeProjectMetrics(
  Iterable<RabWorkItem> allItems,
) {
  final byProject = <String, List<RabWorkItem>>{};
  for (final item in allItems) {
    if (item.projectId.isEmpty) continue;
    byProject.putIfAbsent(item.projectId, () => <RabWorkItem>[]).add(item);
  }
  return <String, ProjectCardMetrics>{
    for (final entry in byProject.entries)
      entry.key: metricsFromItems(withComputedWeights(entry.value)),
  };
}

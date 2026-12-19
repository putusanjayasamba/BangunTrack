import 'package:flutter_test/flutter_test.dart';
import 'package:progres_proyek_rab/features/dashboard/data/rab_calculations.dart';
import 'package:progres_proyek_rab/models/dashboard_models.dart';

RabWorkItem _item({
  required String id,
  String projectId = 'prj-1',
  double volume = 1,
  double unitPrice = 0,
  double weightPercent = 0,
  double progressPercent = 0,
}) {
  return RabWorkItem(
    id: id,
    projectId: projectId,
    name: 'Item $id',
    volume: volume,
    unit: 'm2',
    unitPrice: unitPrice,
    weightPercent: weightPercent,
    progressPercent: progressPercent,
    realizationAmount: 0,
  );
}

void main() {
  group('withComputedWeights', () {
    test('computes weightPercent proportionally from volume * unitPrice', () {
      final weighted = withComputedWeights(<RabWorkItem>[
        _item(id: 'pondasi', volume: 50, unitPrice: 1000000),
        _item(id: 'dinding', volume: 200, unitPrice: 150000),
        _item(id: 'atap', volume: 100, unitPrice: 200000),
      ]);

      expect(weighted[0].weightPercent, closeTo(50, 0.0001));
      expect(weighted[1].weightPercent, closeTo(30, 0.0001));
      expect(weighted[2].weightPercent, closeTo(20, 0.0001));
    });

    test('sets all weights to zero when total RAB value is zero', () {
      final weighted = withComputedWeights(<RabWorkItem>[
        _item(id: 'a', volume: 10, unitPrice: 0, weightPercent: 50),
        _item(id: 'b', volume: 0, unitPrice: 100000, weightPercent: 50),
      ]);

      expect(weighted[0].weightPercent, 0);
      expect(weighted[1].weightPercent, 0);
      expect(withComputedWeights(const <RabWorkItem>[]), isEmpty);
    });
  });

  group('metricsFromItems', () {
    test('returns zero metrics for empty item list', () {
      final metrics = metricsFromItems(const <RabWorkItem>[]);
      expect(metrics.progressPercent, 0);
      expect(metrics.itemCount, 0);
    });

    test('calculates weighted overall progress across RAB items', () {
      final weighted = withComputedWeights(<RabWorkItem>[
        _item(id: 'pondasi', volume: 50, unitPrice: 1000000, progressPercent: 100),
        _item(id: 'dinding', volume: 200, unitPrice: 150000, progressPercent: 50),
        _item(id: 'atap', volume: 100, unitPrice: 200000, progressPercent: 0),
      ]);

      final metrics = metricsFromItems(weighted);
      // (50 * 100 + 30 * 50 + 20 * 0) / 100 = 65%
      expect(metrics.itemCount, 3);
      expect(metrics.progressPercent, closeTo(65, 0.0001));
    });

    test('falls back to unweighted average when all weights are zero', () {
      final metrics = metricsFromItems(<RabWorkItem>[
        _item(id: 'a', weightPercent: 0, progressPercent: 20),
        _item(id: 'b', weightPercent: 0, progressPercent: 80),
      ]);

      expect(metrics.itemCount, 2);
      expect(metrics.progressPercent, closeTo(50, 0.0001));
    });
  });

  group('computeProjectMetrics', () {
    test('groups items by projectId and ignores items without projectId', () {
      final byProject = computeProjectMetrics(<RabWorkItem>[
        _item(
          id: 'p1-a',
          projectId: 'prj-1',
          volume: 10,
          unitPrice: 100000,
          progressPercent: 100,
        ),
        _item(
          id: 'p1-b',
          projectId: 'prj-1',
          volume: 30,
          unitPrice: 100000,
          progressPercent: 0,
        ),
        _item(
          id: 'p2-a',
          projectId: 'prj-2',
          volume: 5,
          unitPrice: 200000,
          progressPercent: 60,
        ),
        _item(
          id: 'orphan',
          projectId: '',
          volume: 10,
          unitPrice: 100000,
          progressPercent: 100,
        ),
      ]);

      expect(byProject.keys, unorderedEquals(<String>['prj-1', 'prj-2']));
      expect(byProject['prj-1']!.itemCount, 2);
      expect(byProject['prj-1']!.progressPercent, closeTo(25, 0.0001));
      expect(byProject['prj-2']!.itemCount, 1);
      expect(byProject['prj-2']!.progressPercent, closeTo(60, 0.0001));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:progres_proyek_rab/features/cost_realization/domain/cost_rules.dart';
import 'package:progres_proyek_rab/models/dashboard_models.dart';

void main() {
  group('CostRules.validateAmount', () {
    test('accepts positive finite amounts', () {
      expect(() => CostRules.validateAmount(1), returnsNormally);
      expect(() => CostRules.validateAmount(150000.5), returnsNormally);
    });

    test('rejects zero, negative, and non-finite amounts', () {
      for (final invalid in <double>[
        0,
        -1,
        -0.01,
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        expect(
          () => CostRules.validateAmount(invalid),
          throwsA(isA<StateError>()),
        );
      }
    });
  });

  group('CostRules.progressBudgetLimit', () {
    test('calculates limit as progressPercent of rabValue', () {
      expect(
        CostRules.progressBudgetLimit(rabValue: 1000000, progressPercent: 40),
        400000,
      );
      expect(
        CostRules.progressBudgetLimit(rabValue: 50000000, progressPercent: 0),
        0,
      );
      expect(
        CostRules.progressBudgetLimit(rabValue: 50000000, progressPercent: 100),
        50000000,
      );
    });

    test('clamps out-of-range progress and handles invalid inputs safely', () {
      expect(
        CostRules.progressBudgetLimit(rabValue: 1000000, progressPercent: -25),
        0,
      );
      expect(
        CostRules.progressBudgetLimit(rabValue: 1000000, progressPercent: 150),
        1000000,
      );
      expect(
        CostRules.progressBudgetLimit(
          rabValue: 1000000,
          progressPercent: double.nan,
        ),
        0,
      );
      expect(
        CostRules.progressBudgetLimit(rabValue: 0, progressPercent: 50),
        0,
      );
      expect(
        CostRules.progressBudgetLimit(rabValue: -1000, progressPercent: 50),
        0,
      );
      expect(
        CostRules.progressBudgetLimit(
          rabValue: double.infinity,
          progressPercent: 50,
        ),
        0,
      );
    });
  });

  group('CostRules.isOverBudget and overBudgetAmount', () {
    test('does not flag realization at or below progress budget limit', () {
      expect(
        CostRules.isOverBudget(
          realizationAmount: 350000,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        isFalse,
      );
      expect(
        CostRules.isOverBudget(
          realizationAmount: 400000,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        isFalse,
      );
      expect(
        CostRules.overBudgetAmount(
          realizationAmount: 400000,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        0,
      );
    });

    test('flags realization above progress budget limit and returns excess', () {
      expect(
        CostRules.isOverBudget(
          realizationAmount: 400001,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        isTrue,
      );
      expect(
        CostRules.overBudgetAmount(
          realizationAmount: 450000,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        50000,
      );
      expect(
        CostRules.isOverBudget(
          realizationAmount: 100000,
          rabValue: 1000000,
          progressPercent: 0,
        ),
        isTrue,
      );
      expect(
        CostRules.overBudgetAmount(
          realizationAmount: 100000,
          rabValue: 1000000,
          progressPercent: 0,
        ),
        100000,
      );
    });
  });

  group('RabWorkItem budget getters', () {
    test('derive rabValue, limit, and overrun status from CostRules', () {
      const item = RabWorkItem(
        id: 'wi-1',
        projectId: 'prj-1',
        name: 'Dinding',
        volume: 200,
        unit: 'm2',
        unitPrice: 150000,
        weightPercent: 30,
        progressPercent: 50,
        realizationAmount: 18000000,
      );

      expect(item.rabValue, 30000000);
      expect(item.progressBudgetLimit, 15000000);
      expect(item.isOverBudget, isTrue);
      expect(item.overBudgetAmount, 3000000);
    });
  });
}

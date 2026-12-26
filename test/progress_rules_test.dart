import 'package:flutter_test/flutter_test.dart';
import 'package:progres_proyek_rab/features/work_items/domain/progress_rules.dart';

void main() {
  group('ProgressRules.validateRange', () {
    test('accepts progress values within 0..100', () {
      for (final valid in <double>[0, 25, 37.5, 100]) {
        expect(() => ProgressRules.validateRange(valid), returnsNormally);
      }
    });

    test('rejects negative, above 100, and non-finite progress', () {
      for (final invalid in <double>[
        -0.1,
        -10,
        100.1,
        150,
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        expect(
          () => ProgressRules.validateRange(invalid),
          throwsA(isA<StateError>()),
        );
      }
    });
  });

  group('ProgressRules.validateTransition', () {
    test('allows equal or increasing progress transitions', () {
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 0,
          newProgress: 0,
        ),
        returnsNormally,
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 25,
          newProgress: 25,
        ),
        returnsNormally,
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 25,
          newProgress: 75,
        ),
        returnsNormally,
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 75,
          newProgress: 100,
        ),
        returnsNormally,
      );
    });

    test('rejects decreasing progress transitions', () {
      // Contoh uji halaman UAS: progres dinding 50% diubah ke 40% ditolak.
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 50,
          newProgress: 40,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains('50'), contains('40')),
          ),
        ),
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 50,
          newProgress: 49,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('50'),
          ),
        ),
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 100,
          newProgress: 99.5,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects out-of-range newProgress even when higher than current', () {
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 50,
          newProgress: 101,
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 0,
          newProgress: -1,
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 10,
          newProgress: double.nan,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('sanitizes corrupted currentProgress so user can recover', () {
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: double.nan,
          newProgress: 20,
        ),
        returnsNormally,
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: -15,
          newProgress: 0,
        ),
        returnsNormally,
      );
      expect(
        () => ProgressRules.validateTransition(
          currentProgress: 150,
          newProgress: 100,
        ),
        returnsNormally,
      );
    });
  });
}

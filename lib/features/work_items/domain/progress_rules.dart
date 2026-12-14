/// Aturan bisnis progres pekerjaan yang tidak bergantung pada widget UI.
///
/// Repository progres memakai aturan ini sebagai satu-satunya sumber validasi
/// agar input dari dialog, API, maupun pengujian diperlakukan sama.
class ProgressRules {
  const ProgressRules._();

  static const double minProgress = 0;
  static const double maxProgress = 100;

  /// Memvalidasi rentang progres 0–100 tanpa membandingkan progres lama.
  static void validateRange(double progress) {
    if (!progress.isFinite ||
        progress < minProgress ||
        progress > maxProgress) {
      throw StateError('Progres harus berada di antara 0 dan 100.');
    }
  }

  /// Memvalidasi perubahan progres terhadap nilai sebelumnya.
  ///
  /// Progres hanya boleh tetap atau naik. Nilai lama yang tidak valid karena
  /// data rusak diperlakukan sebagai 0 agar pengguna masih dapat memperbaiki
  /// data tanpa terjebak selamanya.
  static void validateTransition({
    required double currentProgress,
    required double newProgress,
  }) {
    validateRange(newProgress);

    final current = currentProgress.isFinite
        ? currentProgress.clamp(minProgress, maxProgress).toDouble()
        : minProgress;
    if (newProgress < current) {
      throw StateError(
        'Progres tidak dapat diturunkan dari ${_format(current)} menjadi '
        '${_format(newProgress)}.',
      );
    }
  }

  static String _format(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
  }
}

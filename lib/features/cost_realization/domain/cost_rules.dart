/// Aturan bisnis realisasi biaya yang tidak bergantung pada widget UI.
///
/// Dipakai oleh repository biaya, model item RAB, dan pengujian agar batas
/// peringatan biaya selalu dihitung dengan rumus yang sama.
class CostRules {
  const CostRules._();

  /// Memvalidasi nominal transaksi realisasi.
  ///
  /// Nominal harus berupa angka berhingga dan lebih besar dari nol. Nilai
  /// negatif, nol, `NaN`, dan tak hingga ditolak.
  static void validateAmount(double amount) {
    if (!amount.isFinite) {
      throw StateError(
        'Nominal transaksi realisasi harus berupa angka yang valid.',
      );
    }
    if (amount <= 0) {
      throw StateError(
        'Nominal transaksi realisasi harus lebih besar dari nol.',
      );
    }
  }

  /// Batas realisasi yang wajar berdasarkan nilai item dan progresnya.
  ///
  /// `nilai item = volume × harga satuan`, sedangkan batas realisasi adalah
  /// `nilai item × progres item`. Progres dibatasi 0–100 agar data rusak tidak
  /// menghasilkan batas negatif atau melebihi nilai RAB.
  static double progressBudgetLimit({
    required double rabValue,
    required double progressPercent,
  }) {
    if (!rabValue.isFinite || rabValue <= 0) return 0;
    final progress = progressPercent.isFinite
        ? progressPercent.clamp(0, 100).toDouble()
        : 0;
    return (progress / 100.0) * rabValue;
  }

  /// Peringatan muncul hanya ketika realisasi melebihi batas progres.
  static bool isOverBudget({
    required double realizationAmount,
    required double rabValue,
    required double progressPercent,
  }) {
    return realizationAmount >
        progressBudgetLimit(
          rabValue: rabValue,
          progressPercent: progressPercent,
        );
  }

  /// Selisih realisasi di atas batas progres, atau nol bila masih aman.
  static double overBudgetAmount({
    required double realizationAmount,
    required double rabValue,
    required double progressPercent,
  }) {
    final limit = progressBudgetLimit(
      rabValue: rabValue,
      progressPercent: progressPercent,
    );
    return realizationAmount > limit ? realizationAmount - limit : 0;
  }
}

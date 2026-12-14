/// Utilitas pemformatan mata uang Rupiah dan angka untuk tampilan BangunTrack.
class CurrencyFormatter {
  const CurrencyFormatter._();

  /// Memformat nominal angka ke format Rupiah tanpa spasi (mis. `Rp100.000.000`).
  static String formatIdr(num amount) {
    final isNegative = amount < 0;
    final rounded = amount.abs().round();
    final digits = rounded.toString();

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final positionFromRight = digits.length - i;
      if (i > 0 && positionFromRight % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return '${isNegative ? '-' : ''}Rp$buffer';
  }

  /// Memformat angka volume tanpa `.0` jika bernilai bulat.
  static String formatQuantity(num value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1);
  }
}

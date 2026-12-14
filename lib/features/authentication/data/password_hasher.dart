import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Pembuat dan pemeriksa hash kata sandi lokal.
///
/// Kata sandi asli tidak pernah disimpan. Setiap hash memakai salt acak baru
/// dan ditulis dalam format:
///
/// ```text
/// pbkdf2_sha256$<iterasi>$<salt base64>$<hash base64>
/// ```
///
/// Dengan begitu salt ikut tersimpan di kolom `users.password_hash` tanpa
/// memerlukan kolom tambahan pada skema SQLite.
class PasswordHasher {
  PasswordHasher({
    this.iterations = defaultIterations,
    this.saltLength = 16,
    Random? random,
  }) : _random = random ?? Random.secure();

  /// Jumlah iterasi PBKDF2-HMAC-SHA256.
  ///
  /// Nilai ini cukup kuat untuk aplikasi lokal sekaligus tetap responsif di
  /// Flutter Web yang menjalankan Dart sebagai JavaScript.
  static const int defaultIterations = 100000;

  static const String _algorithm = 'pbkdf2_sha256';
  static const int _keyLength = 32;

  final int iterations;
  final int saltLength;
  final Random _random;

  /// Membuat hash baru dengan salt acak.
  String hash(String password) {
    final salt = Uint8List.fromList(
      List<int>.generate(saltLength, (_) => _random.nextInt(256)),
    );
    final derived = _deriveKey(password, salt, iterations);
    return '$_algorithm\$$iterations\$${base64Encode(salt)}'
        '\$${base64Encode(derived)}';
  }

  /// Memeriksa kata sandi terhadap hash tersimpan.
  ///
  /// Mengembalikan `false` untuk format hash yang tidak dikenal atau rusak,
  /// bukan melempar exception ke layer UI.
  bool verify(String password, String encodedHash) {
    final parts = encodedHash.split(r'$');
    if (parts.length != 4 || parts[0] != _algorithm) return false;

    final parsedIterations = int.tryParse(parts[1]);
    if (parsedIterations == null || parsedIterations <= 0) return false;

    try {
      final salt = base64Decode(parts[2]);
      final expected = base64Decode(parts[3]);
      if (salt.isEmpty || expected.isEmpty) return false;

      final actual = _deriveKey(password, salt, parsedIterations);
      return _constantTimeEquals(actual, expected);
    } on FormatException {
      return false;
    }
  }

  Uint8List _deriveKey(String password, Uint8List salt, int rounds) {
    final hmac = Hmac(sha256, utf8.encode(password));

    // PBKDF2 blok pertama: U1 = HMAC(password, salt || INT(1)).
    var block = Uint8List.fromList(<int>[...salt, 0, 0, 0, 1]);
    var u = hmac.convert(block).bytes;
    final result = Uint8List.fromList(u);

    for (var round = 1; round < rounds; round++) {
      u = hmac.convert(u).bytes;
      for (var index = 0; index < result.length; index++) {
        result[index] ^= u[index];
      }
    }

    return Uint8List.sublistView(result, 0, _keyLength);
  }

  bool _constantTimeEquals(List<int> first, List<int> second) {
    if (first.length != second.length) return false;
    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first[index] ^ second[index];
    }
    return difference == 0;
  }
}

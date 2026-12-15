import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:injectable/injectable.dart';

/// Turns a PIN into a salted PBKDF2 hash, which is slow to guess.
@lazySingleton
class PinHasher {
  const PinHasher({
    @ignoreParam this.iterations = 60000,
    @ignoreParam this.inBackground = true,
  });

  final int iterations;

  /// Keeps the screen smooth. Widget tests cannot wait for isolates.
  final bool inBackground;

  static const _saltLength = 16;

  /// Returns `iterations.salt.hash`.
  Future<String> hash(String pin) async {
    final random = Random.secure();
    final salt = Uint8List.fromList([
      for (var i = 0; i < _saltLength; i++) random.nextInt(256),
    ]);
    final key = await _derive(pin, salt, iterations);
    return '$iterations.${base64.encode(salt)}.${base64.encode(key)}';
  }

  /// Throws a [FormatException] when [stored] was not made by [hash].
  Future<bool> matches(String pin, String stored) async {
    final parts = stored.split('.');
    if (parts.length != 3) throw const FormatException('Not a PIN hash');
    final expected = base64.decode(parts[2]);
    final key = await _derive(
      pin,
      base64.decode(parts[1]),
      int.parse(parts[0]),
    );
    if (key.length != expected.length) return false;
    // Always compares everything, so that the time says nothing.
    var difference = 0;
    for (var i = 0; i < key.length; i++) {
      difference |= key[i] ^ expected[i];
    }
    return difference == 0;
  }

  Future<Uint8List> _derive(String pin, Uint8List salt, int iterations) async =>
      inBackground
      ? Isolate.run(() => pbkdf2(pin, salt, iterations))
      : pbkdf2(pin, salt, iterations);

  /// PBKDF2-HMAC-SHA256 with a 32-byte result.
  static Uint8List pbkdf2(String password, List<int> salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(block);
    for (var i = 1; i < iterations; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= block[j];
      }
    }
    return result;
  }
}

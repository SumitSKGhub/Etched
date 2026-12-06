import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

/// The server certificates our API client is allowed to talk to.
///
/// A pin is the SHA-256 fingerprint of the server's (leaf) certificate.
/// Several pins can be listed so a renewed certificate can be added before
/// the old one expires. Dart does not expose the public key (SPKI) of a
/// certificate, so we pin the whole certificate; that means every renewal
/// needs an app update or an already-shipped backup pin.
class CertificatePins {
  const CertificatePins._(this._fingerprints);

  /// Empty means "no pins configured": every connection is refused.
  static const CertificatePins none = CertificatePins._({});

  /// Parses `AA:BB:..,CC:DD:..` or plain hex, comma or space separated.
  /// Case and colons are ignored.
  factory CertificatePins.parse(String raw) {
    final fingerprints = <String>{};
    for (final part in raw.split(RegExp(r'[,\s]+'))) {
      final hex = part.replaceAll(':', '').toLowerCase();
      if (RegExp(r'^[0-9a-f]{64}$').hasMatch(hex)) fingerprints.add(hex);
    }
    return CertificatePins._(fingerprints);
  }

  final Set<String> _fingerprints;

  bool get isEmpty => _fingerprints.isEmpty;

  /// True only if [der] (the certificate bytes) matches a configured pin.
  /// `null` or no pins -> false, so a misconfiguration blocks traffic
  /// instead of silently disabling the protection.
  bool accepts(Uint8List? der) {
    if (der == null || isEmpty) return false;
    return _fingerprints.contains(hex.encode(sha256.convert(der).bytes));
  }
}

/// Makes [dio] refuse any server whose certificate is not in [pins]. This
/// runs on top of the normal checks (trusted CA, matching host name), it does
/// not replace them. Use for our own backend only, never for RPC providers or
/// wallet relays.
void applyCertificatePinning(Dio dio, CertificatePins pins) {
  dio.httpClientAdapter = IOHttpClientAdapter(
    validateCertificate: (certificate, host, port) {
      final ok = pins.accepts(certificate?.der);
      if (!ok) debugPrint('[security] certificate pin mismatch for $host');
      return ok;
    },
  );
}

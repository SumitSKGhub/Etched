import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:etched/core/network/certificate_pinning.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final certBytes = Uint8List.fromList(List.generate(64, (i) => i));
  final otherBytes = Uint8List.fromList(List.generate(64, (i) => 100 + i));
  final fingerprint = hex.encode(sha256.convert(certBytes).bytes);

  group('CertificatePins', () {
    test('accepts a certificate whose SHA-256 matches', () {
      expect(CertificatePins.parse(fingerprint).accepts(certBytes), isTrue);
    });

    test('rejects a different certificate', () {
      expect(CertificatePins.parse(fingerprint).accepts(otherBytes), isFalse);
    });

    test('ignores case and colons', () {
      final colons = [
        for (var i = 0; i < fingerprint.length; i += 2)
          fingerprint.substring(i, i + 2).toUpperCase(),
      ].join(':');

      expect(CertificatePins.parse(colons).accepts(certBytes), isTrue);
    });

    test('several pins: any one matches (rotation)', () {
      final other = hex.encode(sha256.convert(otherBytes).bytes);
      final pins = CertificatePins.parse('$other, $fingerprint');

      expect(pins.accepts(certBytes), isTrue);
      expect(pins.accepts(otherBytes), isTrue);
    });

    test('no pins configured -> refuses everything (fails closed)', () {
      expect(CertificatePins.parse('').accepts(certBytes), isFalse);
      expect(CertificatePins.none.accepts(certBytes), isFalse);
    });

    test('garbage is not a pin', () {
      final pins = CertificatePins.parse('not-hex, abc123');

      expect(pins.isEmpty, isTrue);
    });

    test('no certificate -> refused', () {
      expect(CertificatePins.parse(fingerprint).accepts(null), isFalse);
    });
  });

  test('applyCertificatePinning installs a validating adapter', () {
    final dio = Dio();

    applyCertificatePinning(dio, CertificatePins.parse(fingerprint));

    final adapter = dio.httpClientAdapter as IOHttpClientAdapter;
    expect(adapter.validateCertificate, isNotNull);
    // The callback refuses a missing certificate.
    expect(adapter.validateCertificate!(null, 'api.example.com', 443), isFalse);
  });
}

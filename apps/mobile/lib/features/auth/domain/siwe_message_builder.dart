/// Builds the plain-text message of EIP-4361 "Sign-In with Ethereum".
///
/// The wallet shows this text to the user and signs exactly these bytes, so
/// the format must match the standard character for character: the server
/// parses it with the `siwe` library.
class SiweMessageBuilder {
  const SiweMessageBuilder({
    required this.domain,
    required this.uri,
    this.statement = 'Sign in to Etched. This request costs no gas.',
  });

  /// Who is asking (must equal the server's SIWE_DOMAIN).
  final String domain;

  /// What the signature is for (RFC 3986 URI).
  final String uri;

  /// One human-readable line. Must not contain a newline.
  final String statement;

  /// [address] must be EIP-55 checksummed, [nonce] comes from the server.
  String build({
    required String address,
    required int chainId,
    required String nonce,
    required DateTime issuedAt,
    Duration validFor = const Duration(minutes: 5),
  }) {
    assert(!statement.contains('\n'), 'statement must be one line');
    final expires = issuedAt.add(validFor);
    return [
      '$domain wants you to sign in with your Ethereum account:',
      address,
      '',
      statement,
      '',
      'URI: $uri',
      'Version: 1',
      'Chain ID: $chainId',
      'Nonce: $nonce',
      'Issued At: ${issuedAt.toUtc().toIso8601String()}',
      'Expiration Time: ${expires.toUtc().toIso8601String()}',
    ].join('\n');
  }
}

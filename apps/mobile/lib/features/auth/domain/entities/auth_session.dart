import 'package:equatable/equatable.dart';

/// A logged-in user: the wallet address the server verified, and the JWT that
/// proves it on later requests.
class AuthSession extends Equatable {
  const AuthSession({required this.address, required this.token});

  final String address;

  /// Bearer token. Treat like a password: never log it.
  final String token;

  /// True if this login belongs to [otherAddress] (case-insensitive: the
  /// wallet and the server may differ in checksum casing).
  bool belongsTo(String otherAddress) =>
      address.toLowerCase() == otherAddress.toLowerCase();

  @override
  List<Object?> get props => [address, token];

  @override
  String toString() => 'AuthSession($address, token: ***)';
}

import 'package:equatable/equatable.dart';

/// One message stored in the MessageBoard contract.
class BoardMessage extends Equatable {
  const BoardMessage({
    required this.id,
    required this.author,
    required this.text,
    required this.timestamp,
  });

  /// Index in the contract's message array (0 = first message ever).
  final int id;

  /// Address of the wallet that posted it.
  final String author;

  final String text;

  /// Block time when it was posted (UTC).
  final DateTime timestamp;

  @override
  List<Object?> get props => [id, author, text, timestamp];
}

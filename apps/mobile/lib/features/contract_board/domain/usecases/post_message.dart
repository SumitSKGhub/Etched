import 'dart:convert';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../repositories/board_repository.dart';

/// Validates a message, then asks the board to post it.
///
/// The contract rejects empty text and anything over 280 *bytes*. Checking
/// here avoids sending a transaction that is certain to revert and burn gas.
class PostMessage {
  const PostMessage(this._repository);

  final BoardRepository _repository;

  /// Same limit as `MAX_LENGTH` in MessageBoard.sol (bytes, not characters).
  static const maxBytes = 280;

  /// Returns the transaction hash on success.
  Future<Result<String>> call(String text) async {
    final trimmed = text.trim();

    if (trimmed.isEmpty) {
      return const Err(ValidationFailure('Message cannot be empty'));
    }
    if (utf8.encode(trimmed).length > maxBytes) {
      return const Err(ValidationFailure('Message is too long'));
    }

    // Return the repository's result unchanged so failures are not hidden.
    return _repository.postMessage(trimmed);
  }
}

import '../../../../core/result/result.dart';
import '../entities/board_message.dart';
import '../repositories/board_repository.dart';

/// Newest messages first.
class GetLatestMessages {
  const GetLatestMessages(this._repository);

  final BoardRepository _repository;

  Future<Result<List<BoardMessage>>> call({int limit = 20}) =>
      _repository.getLatestMessages(limit: limit);
}

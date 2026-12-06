import '../../../../core/result/result.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class RestoreAuthSession {
  const RestoreAuthSession(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession?>> call() => _repository.restoreSession();
}

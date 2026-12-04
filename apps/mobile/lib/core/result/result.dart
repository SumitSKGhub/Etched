import '../error/failure.dart';

/// Outcome of an operation that can fail.
///
/// Repositories return this instead of throwing, so callers (use cases,
/// Blocs) handle failure as ordinary data.
sealed class Result<T> {
  const Result();

  /// Collapses both cases into one value. Forces callers to handle both.
  R when<R>({
    required R Function(T value) ok,
    required R Function(Failure failure) err,
  }) {
    return switch (this) {
      Ok<T>(:final value) => ok(value),
      Err<T>(:final failure) => err(failure),
    };
  }
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}

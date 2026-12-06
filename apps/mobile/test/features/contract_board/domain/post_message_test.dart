import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/contract_board/domain/repositories/board_repository.dart';
import 'package:etched/features/contract_board/domain/usecases/post_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBoardRepository extends Mock implements BoardRepository {}

void main() {
  late MockBoardRepository repository;
  late PostMessage postMessage;

  setUp(() {
    repository = MockBoardRepository();
    postMessage = PostMessage(repository);
  });

  Failure failureOf(Result<String> r) => (r as Err<String>).failure;

  group('rejects without calling the repository', () {
    for (final text in ['', '   ', '\n\t ']) {
      test('empty or whitespace only: ${text.codeUnits}', () async {
        final result = await postMessage(text);

        expect(
          failureOf(result),
          const ValidationFailure('Message cannot be empty'),
        );
        verifyNever(() => repository.postMessage(any()));
      });
    }

    test('281 bytes', () async {
      final result = await postMessage('a' * 281);

      expect(failureOf(result), const ValidationFailure('Message is too long'));
      verifyNever(() => repository.postMessage(any()));
    });

    test('fewer than 280 characters but more than 280 bytes', () async {
      // Each emoji is 4 UTF-8 bytes: 71 emoji = 284 bytes, only 71 characters.
      final result = await postMessage('😀' * 71);

      expect(failureOf(result), const ValidationFailure('Message is too long'));
      verifyNever(() => repository.postMessage(any()));
    });
  });

  group('accepts', () {
    test('exactly 280 bytes and returns the transaction hash', () async {
      final text = 'a' * 280;
      when(() => repository.postMessage(text))
          .thenAnswer((_) async => const Ok('0xhash'));

      final result = await postMessage(text);

      expect((result as Ok<String>).value, '0xhash');
    });

    test('sends the TRIMMED text to the repository', () async {
      when(() => repository.postMessage('hello'))
          .thenAnswer((_) async => const Ok('0xhash'));

      await postMessage('  hello \n');

      verify(() => repository.postMessage('hello')).called(1);
    });

    test('a short multi-byte message is fine', () async {
      when(() => repository.postMessage('héllo 😀'))
          .thenAnswer((_) async => const Ok('0xh'));

      expect(await postMessage('héllo 😀'), isA<Ok<String>>());
    });
  });

  test('passes a repository failure through (not hidden as success)', () async {
    when(() => repository.postMessage(any())).thenAnswer(
      (_) async => const Err(WalletFailure('User rejected the request')),
    );

    final result = await postMessage('hi');

    expect(failureOf(result), const WalletFailure('User rejected the request'));
  });
}

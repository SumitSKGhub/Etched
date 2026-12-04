import 'package:etched/core/error/failure.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sessionA = WalletSession(address: '0xaaa', chainId: 11155111);
  const sessionB = WalletSession(address: '0xbbb', chainId: 11155111);

  test('same session means equal states', () {
    expect(const WalletConnected(sessionA), const WalletConnected(sessionA));
  });

  test('different sessions mean different states', () {
    expect(
      const WalletConnected(sessionA) == const WalletConnected(sessionB),
      isFalse,
    );
    expect(
      const WalletWrongNetwork(sessionA) == const WalletWrongNetwork(sessionB),
      isFalse,
    );
  });

  test('different failures mean different error states', () {
    expect(
      const WalletError(WalletFailure('a')) ==
          const WalletError(WalletFailure('b')),
      isFalse,
    );
  });

  test('Connected and WrongNetwork with the same session differ', () {
    expect(
      const WalletConnected(sessionA) == const WalletWrongNetwork(sessionA),
      isFalse,
    );
  });
}

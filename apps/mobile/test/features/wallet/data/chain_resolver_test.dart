import 'package:etched/features/wallet/data/chain_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sepolia = 11155111;

  test('Sepolia approved: reports Sepolia even if the modal says mainnet', () {
    // The bug seen on device: modal's selectedChain defaulted to mainnet.
    expect(
      resolveChainId(
        expected: sepolia,
        approvedChains: ['eip155:11155111'],
        selectedChain: '1',
        sessionChain: 'eip155:1',
      ),
      sepolia,
    );
  });

  test('real MetaMask data: approved Sepolia + mainnet, SDK says mainnet', () {
    // Captured from a device: session.chainId sorts "eip155:1" before
    // "eip155:11155111" as strings, so the SDK reported mainnet.
    expect(
      resolveChainId(
        expected: sepolia,
        approvedChains: ['eip155:11155111', 'eip155:1'],
        selectedChain: null,
        sessionChain: 'eip155:1',
      ),
      sepolia,
    );
  });

  test('Sepolia approved among several chains', () {
    expect(
      resolveChainId(
        expected: sepolia,
        approvedChains: ['eip155:1', 'eip155:11155111', 'eip155:137'],
        selectedChain: '137',
      ),
      sepolia,
    );
  });

  test('Sepolia not approved: reports the modal selection', () {
    expect(
      resolveChainId(
        expected: sepolia,
        approvedChains: ['eip155:1'],
        selectedChain: '1',
      ),
      1,
    );
  });

  test('Sepolia not approved, no selection: falls back to session chain', () {
    expect(
      resolveChainId(
        expected: sepolia,
        approvedChains: ['eip155:137'],
        sessionChain: 'eip155:137',
      ),
      137,
    );
  });

  test('nothing known returns null', () {
    expect(resolveChainId(expected: sepolia, approvedChains: []), isNull);
  });

  test('garbage input does not throw', () {
    expect(
      resolveChainId(
        expected: sepolia,
        approvedChains: ['not-a-chain'],
        selectedChain: 'abc',
      ),
      isNull,
    );
  });
}

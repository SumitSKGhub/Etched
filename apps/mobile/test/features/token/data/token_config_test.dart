import 'dart:convert';

import 'package:etched/core/config/app_config.dart';
import 'package:etched/features/token/data/erc20_abi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

void main() {
  test('token address is a valid EIP-55 checksummed address', () {
    expect(
      () => EthereumAddress.fromHex(AppConfig.tokenAddress, enforceEip55: true),
      returnsNormally,
    );
  });

  test('token is configured (not the zero address)', () {
    expect(AppConfig.isTokenConfigured, isTrue);
  });

  test('ERC-20 ABI has the standard functions we call', () {
    final abi = ContractAbi.fromJson(erc20AbiJson, 'ERC20');
    expect(
      abi.functions.map((f) => f.name),
      containsAll(['balanceOf', 'transfer', 'decimals', 'symbol']),
    );
    expect(() => json.decode(erc20AbiJson), returnsNormally);
  });
}

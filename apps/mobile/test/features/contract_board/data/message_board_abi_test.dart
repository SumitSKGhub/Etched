import 'dart:convert';

import 'package:etched/core/config/app_config.dart';
import 'package:etched/features/contract_board/data/message_board_abi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

void main() {
  test('contract address is a valid EIP-55 checksummed address', () {
    expect(
      () => EthereumAddress.fromHex(
        AppConfig.messageBoardAddress,
        enforceEip55: true,
      ),
      returnsNormally,
    );
  });

  test('ABI parses and exposes the expected functions and event', () {
    final abi = ContractAbi.fromJson(messageBoardAbiJson, 'MessageBoard');
    final names = abi.functions.map((f) => f.name).toSet();

    expect(names, containsAll(['postMessage', 'messageCount', 'getMessages']));
    expect(abi.events.map((e) => e.name), contains('MessagePosted'));
  });

  test('Dart ABI string is valid JSON', () {
    expect(() => jsonDecode(messageBoardAbiJson), returnsNormally);
  });
}

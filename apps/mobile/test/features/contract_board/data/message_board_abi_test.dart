import 'dart:convert';

import 'package:etched/core/config/app_config.dart';
import 'package:etched/features/contract_board/data/message_board_abi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web3dart/web3dart.dart';

void main() {
  test('contract address has a valid format (0x + 40 hex chars)', () {
    expect(
      RegExp(r'^0x[0-9a-fA-F]{40}$').hasMatch(AppConfig.messageBoardAddress),
      isTrue,
    );
    // TODO(stage-4): validate the EIP-55 checksum once `wallet` is a direct
    // dependency (EthereumAddress.fromHex(..., enforceEip55: true)).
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

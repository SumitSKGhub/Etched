/// `0xAbC123...9dEf` style short form for display.
String shortAddress(String address) {
  if (address.length <= 12) return address;
  return '${address.substring(0, 6)}…${address.substring(address.length - 4)}';
}

String chainName(int chainId) => switch (chainId) {
  11155111 => 'Sepolia',
  1 => 'Ethereum Mainnet',
  _ => 'Chain $chainId',
};

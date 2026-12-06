/// Block explorer page for a Sepolia transaction.
Uri sepoliaTxUri(String transactionHash) =>
    Uri.https('sepolia.etherscan.io', '/tx/$transactionHash');

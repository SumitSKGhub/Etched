/// Where the login token lives on the device. Implementations must keep it in
/// encrypted storage (never Hive, never SharedPreferences).
abstract interface class TokenStore {
  Future<String?> read();

  Future<void> write(String token);

  Future<void> delete();
}

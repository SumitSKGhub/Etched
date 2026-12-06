# Security notes

Testnet only (Sepolia). No real funds. These are the protections the app has
and, just as important, what they do **not** cover.

## Keys and secrets
- The app never holds a private key or mnemonic. Signing happens in the
  user's wallet app (WalletConnect). Nothing key-related is sent to our API.
- The login token (JWT) is stored in `flutter_secure_storage` (Android
  Keystore backed), never in Hive or plain preferences.
- Build secrets (RPC URL, WalletConnect project id, pins) come from
  `--dart-define-from-file=config/<flavor>.json`. Those files are git-ignored;
  only `config/example.json` is committed.

## Biometric gate before sending
- `SendTokenBloc` and `BoardBloc` call `SendGuard.confirm` before asking the
  wallet to send anything. The OS shows fingerprint/face, or the device
  PIN/pattern as fallback (`local_auth`, `biometricOnly: false`).
- Cancel, failure or any unexpected error means **no send** (fails closed).
- A phone with no screen lock at all cannot send; the user is told to set one.
- The gate is behind a flag (`SendGuard.enabled`). Stage 8 wires it to the
  Remote Config key `biometric_lock_enabled`.
- Not covered: the wallet app has its own approval; this gate protects the
  step inside *our* app.

## Certificate pinning (own API only)
- Staging and prod accept only an API server whose **leaf certificate SHA-256
  fingerprint** is in `API_CERT_SHA256` (comma separated, so a renewed
  certificate can be shipped ahead of time). The normal checks (trusted CA,
  host name) still apply first.
- Dart cannot read a certificate's public key, so we pin the whole
  certificate, not the key. Every renewal therefore needs a pin already
  shipped or an app update.
- No pins configured = every connection refused, and `missingSecrets` flags
  it in debug builds. Pinned builds also require an `https://` API URL.
- Dev is not pinned (plain HTTP to localhost via `adb reverse`/10.0.2.2).
- Not applied to RPC providers or wallet relays, on purpose.
- Verified by unit tests of the fingerprint logic. **Not yet tested against a
  real TLS server**: there is no deployed staging API.

Get a fingerprint:

```bash
openssl s_client -connect api.example.com:443 -servername api.example.com </dev/null 2>/dev/null \
  | openssl x509 -noout -fingerprint -sha256
```

## Logging
- `AppBlocObserver` logs only event/state *type names*, never payloads, so
  tokens, addresses and signed messages cannot reach logs.
- Remaining `debugPrint` calls log public data only (chain ids, error types)
  and the wallet one is debug-build only.
- Stage 8: crash reports and analytics get the same rule (no keys, no
  addresses, no tokens).

## Known gaps
- No root/jailbreak detection, no screenshot blocking, no auto-lock timer.
- Wallet connection sessions are managed by the Reown SDK's own storage.
- Pending-transaction history in Hive is not encrypted (hashes and short
  summaries only, all public on-chain).

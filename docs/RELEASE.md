# Release guide

Testnet only. Even the **prod** flavor points at Sepolia: "prod" is the
release-grade build, not a mainnet build.

## Flavors

| Flavor | App name | Application ID | Entry point | Pinned API? |
|--------|----------|----------------|-------------|-------------|
| dev | Etched Dev | `com.sumitkamble.etched.dev` | `lib/main_dev.dart` | no (plain HTTP to localhost allowed) |
| staging | Etched Staging | `com.sumitkamble.etched.staging` | `lib/main_staging.dart` | yes |
| prod | Etched | `com.sumitkamble.etched` | `lib/main_prod.dart` | yes |

Run from `apps/mobile/`:

```bash
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.json
```

Build config lives in git-ignored `config/<flavor>.json` (see
`config/example.json`). Staging/prod also need `API_BASE_URL` (https),
`SIWE_DOMAIN` and `API_CERT_SHA256` (see [SECURITY.md](SECURITY.md)).

## Signing the release build (Android)

### One-time: create an upload key

```bash
keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000
```

Keep `upload-keystore.jks` and its passwords somewhere safe (password
manager). **Never commit them.** If you lose the key you cannot update the
app under the same listing (Play App Signing can reset an *upload* key, but
only if you enrolled).

### Local signed build

Create `apps/mobile/android/key.properties` (git-ignored):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=upload-keystore.jks
```

Put the keystore at `apps/mobile/android/app/upload-keystore.jks`
(`storeFile` is relative to `android/app/`; also git-ignored), then:

```bash
flutter build apk --release --flavor prod -t lib/main_prod.dart \
  --dart-define-from-file=config/prod.json
flutter build appbundle --release --flavor prod -t lib/main_prod.dart \
  --dart-define-from-file=config/prod.json
```

Without `key.properties` the release build is signed with the debug key so
`flutter run --release` still works. **Such a build must never be published.**

## Automated release (GitHub Actions)

`.github/workflows/release.yml` runs on a version tag:

```bash
git tag v1.0.0 && git push origin v1.0.0
```

It runs `flutter analyze` and `flutter test` first, then builds the signed
prod APK and App Bundle and uploads them as the run's artifacts.

Repository secrets to add (Settings -> Secrets and variables -> Actions):

| Secret | What |
|--------|------|
| `ANDROID_KEYSTORE_BASE64` | `base64 -i upload-keystore.jks` output |
| `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_PASSWORD` / `ANDROID_KEY_ALIAS` | from the keystore |
| `RPC_URL`, `REOWN_PROJECT_ID` | same values as local config |
| `API_BASE_URL` | https URL of the deployed API |
| `SIWE_DOMAIN` | must equal the API's `SIWE_DOMAIN` |
| `API_CERT_SHA256` | fingerprint(s) of the API certificate |
| `GOOGLE_SERVICES_JSON_BASE64` | optional; Firebase config containing the prod app (`com.sumitkamble.etched`). Without it the build has monitoring off |

> Status: this workflow has **not been run yet**. It needs the secrets above
> and a deployed HTTPS API. Treat the first tag as a dry run and read the
> logs.

## Play Console staged rollout (documented, not automated)

1. Play Console -> your app -> Production (or a testing track) -> Create new
   release. Upload the `.aab`.
2. Pick **Staged rollout** and start at a small percentage (e.g. 5-10%).
3. Watch Crashlytics (crash-free users, new issues) for a day.
4. Healthy: raise to 20% -> 50% -> 100% (Manage release -> Update rollout).
   Unhealthy: **Halt rollout**, fix, ship a higher `versionCode`.
5. Use an Internal or Closed testing track first for the very first upload.

`versionCode`/`versionName` come from `version:` in `pubspec.yaml`
(`1.0.0+1` = name 1.0.0, code 1). Every upload needs a higher code.

## Feature flags (Firebase Remote Config)

Flags let you switch features without a new release. Setup in
[FIREBASE.md](FIREBASE.md).

| Flag | Default | Use |
|------|---------|-----|
| `token_send_enabled` | true | Emergency stop for sending tokens |
| `biometric_lock_enabled` | true | Fingerprint/PIN before sending |

Typical use during a rollout: ship with the flag on, and if a bug shows up in
the new send flow, set `token_send_enabled=false` and publish. Users pick it
up on their next app start or pull-to-refresh (within the 1 hour fetch
cache). Flags default to "on" when offline.

## Release checklist

- [ ] `flutter analyze` clean, `flutter test` green (CI shows this)
- [ ] Version bumped in `pubspec.yaml`
- [ ] Prod build installed and smoke-tested on a real phone: connect, sign in,
      send, post, history, biometric prompt
- [ ] Crashlytics receives a test crash from the **same** build type
- [ ] Remote Config flags published with the intended values
- [ ] Tag pushed, artifacts downloaded and checked: `keytool -printcert -jarfile app-prod-release.apk`
      shows YOUR key, not the Android debug key

# Firebase setup (Crashlytics, Analytics, Remote Config)

The app runs **without** Firebase: if `google-services.json` is missing,
`Monitoring.initialize()` falls back to no-ops (crash reports, analytics and
remote flags off, flags use local defaults). CI builds that way on purpose.
To turn monitoring on you add the config files **locally**. They are
git-ignored; never commit them.

## 1. Create the project
1. https://console.firebase.google.com -> Add project (Analytics on).
2. Add an **Android app** for each flavor you want to see data from. The
   package names are:
   - dev: `com.sumitkamble.etched.dev`
   - staging: `com.sumitkamble.etched.staging`
   - prod: `com.sumitkamble.etched`
   Start with **dev** only if you like; add the others later.
3. Download `google-services.json` (it can contain several apps) and save it as
   `apps/mobile/android/app/google-services.json`.
   (Per-flavor copies in `android/app/src/<flavor>/google-services.json` also
   work.) The build detects the file and enables the Firebase Gradle plugins.

## 2. Crashlytics
1. Console -> Crashlytics -> Enable.
2. Run the **dev** build, open Home, tap **Test crash (dev only)**. The app
   closes. Reopen it, wait a few minutes: the crash appears in the console.
   Take a screenshot for the portfolio.
3. Reports contain error *type* and stack only; messages are withheld.

## 3. Analytics
Events sent (no addresses, hashes, amounts or text in any parameter):

| Event | When |
|-------|------|
| `wallet_connect_started` / `_succeeded` / `_failed` | Connect button flow |
| `siwe_login_succeeded` | Sign in with Ethereum finished |
| `message_posted` | Board post confirmed |
| `tx_sent` (`kind`: token/board) | Hash received, waiting for block |
| `tx_confirmed` (`kind`) | Included in a block |
| `tx_failed` (`kind`) | Reverted or confirmation timed out |

To watch live: `adb shell setprop debug.firebase.analytics.app com.sumitkamble.etched.dev`
then console -> Analytics -> DebugView.

## 4. Remote Config flags
Create these **boolean** parameters (names must match exactly), then Publish:

| Key | Default | Effect |
|-----|---------|--------|
| `token_send_enabled` | true | false: Send button disabled, tap shows "Sending is turned off right now." |
| `biometric_lock_enabled` | true | false: skips the fingerprint/PIN prompt before sending |

- Values are fetched at app start and on pull-to-refresh on Home. Release
  builds cache for 1 hour; debug builds fetch every time.
- If a fetch fails the last values (or the local defaults) stay.
- Security note: `biometric_lock_enabled` can only be switched by someone with
  access to the Firebase project. Keep that account protected (2FA). Consider
  removing this flag before a real-money app.

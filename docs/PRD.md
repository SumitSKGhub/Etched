# PRD — Chain Board (Flutter dApp MVP)

## 1. Purpose
Build a small but production-style blockchain mobile app that:
1. Demonstrates the skills a "Blockchain Mobile Application Developer" role asks for: wallet integration, wallet authentication, smart contract interaction, token transactions, Web3 libraries, secure key handling.
2. Doubles as proof for general mobile engineering gaps: CI/CD, automated tests, crash/performance monitoring, release management, Bloc, offline storage, mobile security, clean architecture.

Target: a working MVP in about one day, built stage by stage in learning mode (see `CLAUDE.md`). Testnet only (Sepolia).

## 2. Non-goals
- No mainnet, no real money, no custody of user funds.
- No token swaps, NFTs, DeFi, multi-chain support, or push notifications.
- No database in the MVP: the backend keeps login nonces in memory only.
- No App Store / Play Store publishing (a signed APK/TestFlight build is optional).
- No marketing UI polish beyond a clean, consistent Material 3 look.

## 3. Users and stories
Primary user: someone with a crypto wallet app (e.g. MetaMask) on their phone.
- As a user, I can connect my wallet so the app knows my address.
- As a user, I can sign in by signing a message, without a password.
- As a user, I can see my Sepolia ETH balance and the connected network.
- As a user, I can post a short message to an on-chain board and read other people's messages.
- As a user, I can send a test ERC-20 token to another address and watch the transaction status.
- As a user, I can see my recent transactions even when offline.
- As a user, sensitive actions need my fingerprint/face.

## 4. Features and acceptance criteria

### F1 — Wallet connection (WalletConnect / Reown)
- "Connect wallet" opens the wallet picker/deep link; on approval the app shows the shortened address and chain.
- Session persists across app restarts; "Disconnect" clears it.
- Handles: user rejects, wallet app missing, wrong network (prompt to switch to Sepolia), session expired.
- State is managed by `WalletBloc`; the Reown SDK is only used inside the wallet data source.

### F2 — Sign-In with Ethereum (SIWE)
- After connect, the user taps "Sign in"; the app requests a nonce from the backend, builds the SIWE message, asks the wallet to sign it, sends message + signature to the backend, and stores the returned JWT in secure storage.
- Backend: a small NestJS service in `apps/api` of the monorepo (details in section 4A): `POST /auth/nonce` (returns a one-time nonce), `POST /auth/verify` (verifies the signature with the `siwe` library, checks nonce, domain, chainId and expiry, returns a JWT), `GET /me` (JWT-protected, returns the address).
- Acceptance: signing in with a wrong signature, reused nonce or expired message is rejected; logout deletes the JWT.
- The private key is never involved on the app side beyond the wallet's own signing.

### F3 — Balance and network
- Show native Sepolia ETH balance (via RPC with `web3dart`), chain name and chain ID, with pull-to-refresh.
- Loading, error and empty states are all handled. Balance is formatted in ETH, not wei.

### F4 — Smart contract: MessageBoard
- Contract (`contracts/MessageBoard.sol`, deployed on Sepolia via Remix or Hardhat by the developer; Claude explains each line):
  - a `Message` record with author address, text and timestamp,
  - `postMessage(string text)` (reject empty or over 280 characters),
  - read functions to get the message count and a page of messages,
  - an event emitted on every post.
- App: a Board screen lists the latest messages (read, free) and has a "Post" box that sends a transaction (write, costs gas, needs wallet approval).
- Acceptance: a posted message appears after the transaction confirms; failure and rejection are shown clearly; the contract ABI and address come from config, not hard-coded in widgets.

### F5 — Token transfer (ERC-20, test token)
- Developer deploys or reuses a standard test ERC-20 on Sepolia. App shows token balance and a Send screen (recipient, amount).
- Validation: checksum address, positive amount, not more than balance.
- Confirm screen shows recipient, amount and estimated fee. Biometric prompt before sending (feature-flagged).
- Transaction states: pending → confirmed / failed, with a link to the block explorer. Double-tap protection (one send at a time).

### F6 — Offline transaction history
- Every transaction the app sends is stored locally (Hive) with hash, type, amount, status, timestamp.
- History screen works with no network; pending items are re-checked when the app comes back online.
- Cache can be cleared; data is per connected address.

### F7 — Mobile security
- JWT and (if the optional in-app wallet is built) mnemonic in `flutter_secure_storage`.
- Biometric gate with `local_auth` for sending and for revealing sensitive data; sensible fallback if biometrics are unavailable.
- Certificate pinning on the Dio client for our backend, switchable per flavor.
- No secrets in logs; crash reports and analytics contain no keys or personal data.
- Optional stretch: in-app wallet generated from a mnemonic (explain BIP-39/BIP-44), using an isolate for key derivation.

### F8 — Monitoring and feature flags
- Firebase Crashlytics: uncaught Flutter, platform and Bloc errors reported; one deliberate test crash to prove it works.
- Firebase Analytics events: `wallet_connect_started/succeeded/failed`, `siwe_login_succeeded`, `message_posted`, `tx_sent`, `tx_confirmed`, `tx_failed`.
- Remote Config flags: `token_send_enabled`, `biometric_lock_enabled`, with safe local defaults.
- Basic performance check with Flutter DevTools (frame times on the Board list, memory on history) with notes in `docs/PERFORMANCE.md`.

## 4A. Backend API and data storage

**Repository:** one monorepo.
```
chain-board/
  apps/mobile/   # Flutter
  apps/api/      # NestJS SIWE service
  contracts/     # MessageBoard.sol
  docs/  .github/workflows/
```

**Why a backend at all:** only SIWE login. Balance, contract reads/writes and token sends go straight from the app to the blockchain. The blockchain holds the dApp's own data.

**Data storage decision: no database for the MVP.**
- Login nonces are stored in an in-memory `Map` in the API process (RAM only; not disk, not browser or phone local storage).
- Each nonce is random, single use, expires after 5 minutes and is deleted when used; a timer sweeps expired ones.
- Consequence, accepted on purpose: restarting the API wipes nonces (the user simply requests a new one), and it only works with one running instance. Document this in `apps/api/README.md`.
- The store sits behind a `NonceStore` interface so Postgres/Redis can replace it later (a good "next step" talking point for interviews).
- There is no users table. The wallet address (from the verified signature) is the identity and goes in the JWT `sub` claim. The JWT is stored on the phone in secure storage.

**API contract**
| Endpoint | Auth | Purpose |
|---|---|---|
| `POST /auth/nonce` | none (rate-limited) | Returns `{ nonce }` and its expiry |
| `POST /auth/verify` | none | Body: SIWE message + signature. Returns `{ token }` if signature, nonce, domain, chainId and expiry are valid; consumes the nonce |
| `GET /me` | JWT | Returns `{ address }` |

**Backend acceptance criteria**
- Wrong signature, reused nonce, expired nonce, wrong domain or wrong chainId are rejected with clear 4xx errors.
- Jest unit tests for the nonce store and auth service; one e2e test of the full login with a test wallet.
- Configuration through environment variables with a committed `.env.example`.
- Runs locally with one command. For the mobile app to reach it: Android emulator `10.0.2.2:3000`, real phone via laptop LAN IP or a tunnel (dev-only cleartext/ATS exceptions).
- Deployment (e.g. to the developer's Coolify VPS) is optional and outside the one-day scope.

## 5. Engineering requirements
- **Architecture:** Bloc + feature-first Clean Architecture exactly as described in `CLAUDE.md`.
- **Flavors / build variants:** dev, staging, prod (names, IDs, config).
- **Monorepo CI/CD:** GitHub Actions with separate jobs and path filters per app (mobile: analyze, test, coverage, build; API: lint, Jest, build); release job on tags. Fastlane or Codemagic is optional: if added, keep it small and documented.
- **Testing:** unit (use cases, repositories), Bloc tests, widget tests for Wallet and Send screens, one integration test of the happy path with a fake wallet data source.
- **Release management docs** (`docs/RELEASE.md`): signing setup, versioning scheme, how a staged rollout would be done in Play Console, how feature flags are used.
- **Performance:** use an isolate for at least one CPU-heavy job (e.g. key derivation or hashing); platform channel is optional and only if a real need appears.

## 6. Stage plan (one day, learning mode)
Each stage: explain → build → explain code → quiz → developer writes one piece. Time boxes are guidance.

| # | Stage | Time | Output |
|---|-------|------|--------|
| 0 | Concepts primer: wallet, keys, signing, gas, nonce, testnet, smart contract, ABI, RPC, ERC-20, SIWE | 45 min | Developer can explain the flow aloud |
| 1 | Project foundation: monorepo folders, flavors, DI, router, theme, `Result`/`Failure`, BlocObserver, lint, first CI run | 75 min | App boots in dev flavor, CI green |
| 2 | Smart contract: read the spec, deploy MessageBoard to Sepolia, verify on explorer | 45 min | Contract address + ABI in config |
| 3 | Wallet feature (F1): domain → data → Bloc → UI, plus tests | 90 min | Real wallet connects |
| 4 | Balance (F3) and contract board (F4) | 90 min | Read and post messages |
| 5 | SIWE login (F2) with the NestJS endpoints | 75 min | JWT in secure storage |
| 6 | Token send (F5) and offline history (F6) | 90 min | Send + history |
| 7 | Security (F7) | 45 min | Biometric gate + pinning |
| 8 | Monitoring and flags (F8) | 45 min | Crashlytics test crash visible |
| 9 | Test hardening, CI release job, docs, README with screen recording | 60 min | Portfolio-ready repo |

**If time runs short, cut in this order:** optional in-app wallet → pinning → Remote Config → integration test. Never cut: wallet connect, contract read/write, SIWE, a token or ETH transaction, Bloc tests, CI.

## 7. Resume gap map
| Gap | Where it is covered | Proof to show |
|---|---|---|
| 1. Mobile CI/CD | Stage 1 and 9: GitHub Actions (+ optional Fastlane/Codemagic) | Green workflow runs, release artifact |
| 2. Automated testing | Every stage: unit, Bloc, widget, integration | Coverage report in CI |
| 3. Crash/performance monitoring | F8: Crashlytics, Analytics, Remote Config, DevTools notes | Console screenshot, `docs/PERFORMANCE.md` |
| 4. Release management | Flavors, signing, `docs/RELEASE.md`, feature flags | Flavor builds, RELEASE doc |
| 5. Other state management (Bloc) | Whole app is Bloc | Repo |
| 6. Offline storage named | F6: Hive CE | Offline history demo |
| 7. Mobile security | F7: secure storage, biometrics, pinning | Code + short security note in README |
| 8. Architecture / performance | Clean architecture, DevTools profiling, isolate (platform channel optional) | Architecture diagram in README |
| 9. Cloud (AWS/GCP) | Only partly: Firebase is Google Cloud. Do NOT claim AWS/GCP depth. | Optional later: deploy the NestJS API on GCP/AWS |
| 10. Agile/Scrum wording | Resume wording only; no build work | Rewrite bullets truthfully |
| 11. Measurable impact | Resume wording only, using real numbers (downloads, crash-free rate once Crashlytics runs) | Real metrics only |

**Truthfulness rule:** add a skill to the resume only after it is built and the developer can explain it. Claude must remind the developer of this at the end.

## 8. Prerequisites the developer must do (Claude should ask for these when needed)
- Create the monorepo and GitHub repo; create the Flutter project in `apps/mobile` and the NestJS project in `apps/api`; add packages by hand (`pubspec.yaml`, `package.json`).
- Create an Alchemy or Infura account (free) for a Sepolia RPC URL.
- Create a Reown (WalletConnect) project ID.
- Install MetaMask (or another wallet) on a phone and get Sepolia test ETH from a faucet.
- Create a Firebase project and add the Android/iOS config files locally (never commit them).
- Have a device or emulator; WalletConnect deep links work best on a real phone.

## 9. Definition of done
- All "never cut" features work end to end on Sepolia with a real wallet.
- `flutter analyze` is clean; tests pass locally and in CI; coverage report is generated.
- Three flavors build; a signed release build is produced by CI or documented steps.
- Crashlytics shows at least one deliberate test crash; analytics events are visible.
- README has: what a dApp is, architecture diagram, setup steps, screenshots or a screen recording, security notes, and the resume-ready bullet points.
- The developer can explain, without help: signing, gas, nonce, why keys stay on the device, how SIWE works, and why Bloc + Clean Architecture were used.

## 10. Risks
- **WalletConnect/Reown setup** (project ID, iOS URL schemes, Android queries) is the most likely time sink. Start it early in Stage 3 and test on a real device.
- **Package API drift** (`reown_appkit`, `local_auth`, `web3dart`): check the installed version's docs before coding.
- **Testnet faucets** can be slow or rate-limited: get test ETH before starting.
- **Firebase setup** per flavor takes time: do it in Stage 8, not earlier.
- **Scope creep:** anything outside this PRD needs the developer's approval.

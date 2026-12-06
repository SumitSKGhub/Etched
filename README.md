# Etched

A Flutter mobile dApp on the **Ethereum Sepolia testnet**. Connect a crypto
wallet, sign in with Ethereum (SIWE), read your balance, post messages to a
small smart contract, send a test ERC-20 token, and keep an offline history of
what you sent.

> **Testnet only. No mainnet, no real funds.** Even the "prod" build points at
> Sepolia.

Built as a learning and portfolio project: the goal was to practice
Bloc + Clean Architecture, testing, CI/CD, release management, mobile security,
offline storage and monitoring on something real.

## What is a dApp, in one paragraph
A normal app talks to a company's server that owns the data. A dApp talks to a
**blockchain** (here, Ethereum's test network) where a **smart contract**
holds the rules and data. The user's **wallet** (MetaMask, etc.) holds their
private key and signs actions; the app never sees the key. Sending a
transaction costs **gas** (paid in test ETH), and it is *pending* until a
block includes it.

## Features

| | Feature | Notes |
|--|---------|-------|
| F1 | Wallet connect | Reown (WalletConnect), session restore, wrong-network handling |
| F2 | Sign in with Ethereum | NestJS API issues a one-time nonce, verifies the signature, returns a JWT (in secure storage) |
| F3 | Balances | ETH and the ETCH test token |
| F4 | Message board | Read/post on the `MessageBoard` contract |
| F5 | Send ETCH | Validated address + amount, confirm screen with estimated fee, biometric gate |
| F6 | History | Hive cache, works offline, pending transactions re-checked on open |
| F7 | Security | Secure storage, biometric gate, certificate pinning for our API |
| F8 | Monitoring | Crashlytics, Analytics, Remote Config flags |

## Architecture

**Bloc + feature-first Clean Architecture.** In MVVM terms: the widget is the
View, the Bloc is the ViewModel, the use cases and repositories are the Model.

```mermaid
flowchart LR
  UI[Widget<br/>presentation] -->|event| Bloc
  Bloc -->|state| UI
  Bloc --> UC[Use case<br/>domain]
  UC --> Repo[[Repository interface<br/>domain]]
  RepoImpl[Repository impl<br/>data] -.implements.-> Repo
  RepoImpl --> DS[Data source<br/>web3dart / Reown / Dio / Hive]
  DS --> Ext[(Blockchain, wallet,<br/>API, disk)]
```

Dependency rule: `presentation -> domain <- data`. `domain` is pure Dart.
SDKs (web3dart, Reown, Dio, Hive, Firebase, local_auth) are details behind
interfaces, which is also what makes everything testable with fakes.

```
etched/
  apps/mobile/   Flutter app (lib/features/<feature>/{domain,data,presentation})
  apps/api/      NestJS SIWE service (no database; in-memory nonce store)
  contracts/     MessageBoard.sol, EtchedToken.sol (+ ABIs)
  docs/          PRD, RELEASE, SECURITY, FIREBASE, PERFORMANCE
  .github/workflows/   mobile CI, api CI, release
```

Conventions: sealed events/states with Equatable, `droppable()` on sends so a
double tap cannot send twice, repositories return `Result<T>` with a typed
`Failure` (Blocs never see raw SDK exceptions), no code generation.

## Testing

- Unit tests for use cases, repositories and data sources (mocktail)
- `bloc_test` for every Bloc, success and failure paths
- Widget tests for the key screens
- `test/integration/app_flow_test.dart`: the whole app (real router, blocs,
  use cases, repositories) through connect -> SIWE -> send -> post -> history,
  with fakes only at the edges. It runs with plain `flutter test` (no device).
  It is **not** an on-device test; that would need the `integration_test`
  package.
- API: Vitest unit tests plus one supertest e2e login flow
- CI uploads an `lcov` coverage report. At the last local run, line coverage
  was about 98% in `domain`, 92% in Bloc code, 96% in other presentation code,
  and 55% in `data` (the thin SDK wrappers: Reown, web3dart, Firebase).

## Run it

Prerequisites: Flutter (see `.github/workflows/mobile.yml` for the pinned
version), a phone or emulator, a wallet app with Sepolia test ETH, a free
Sepolia RPC URL (Alchemy/Infura) and a Reown project ID.

```bash
# 1. API (for sign-in)
cd apps/api
cp .env.example .env            # set JWT_SECRET
npm install --legacy-peer-deps
npm run start:dev

# 2. App
cd apps/mobile
cp config/example.json config/dev.json   # fill RPC_URL, REOWN_PROJECT_ID
flutter pub get
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.json
```

Real phone over wireless debugging: `adb reverse tcp:3000 tcp:3000` so the app
can reach the API on your computer (re-run it if the debug connection resets).

Firebase is optional; without `google-services.json` the app runs with
monitoring off. See [docs/FIREBASE.md](docs/FIREBASE.md).

## Security

Short version (details and known gaps in [docs/SECURITY.md](docs/SECURITY.md)):
keys never leave the user's wallet, the login token lives in secure storage,
sending needs a biometric/PIN confirmation, the API client is certificate
pinned in staging/prod, and logs, crash reports and analytics carry no
addresses, tokens or message text.

## Release and operations

Flavors, signing, the tag-triggered release workflow, Play staged rollout and
feature flags: [docs/RELEASE.md](docs/RELEASE.md). Performance method:
[docs/PERFORMANCE.md](docs/PERFORMANCE.md).

## Status and honest limits

- Android only (no iOS project in the repo).
- The release workflow and certificate pinning are implemented but **not yet
  exercised against real infrastructure** (no deployed HTTPS API, no secrets
  configured).
- Pending transactions that get dropped by the network stay "pending".
- History is re-checked on app start, History open and pull-to-refresh, not
  when connectivity returns.
- `docs/PERFORMANCE.md` has the method but no measurements yet.

## Screenshots / recording
_Add here: Crashlytics test crash, DebugView events, send flow recording._

# CLAUDE.md — Chain Board (Flutter dApp)

Read this file first, then `PRD.md`. This file says HOW to work; the PRD says WHAT to build.

## 1. Project in one paragraph
Chain Board is a Flutter mobile dApp on the Ethereum **Sepolia testnet**. Users connect a crypto wallet, sign in with Ethereum (SIWE), read their balance, post messages to a small smart contract, and send a test ERC-20 token. It is a portfolio project that also closes specific resume gaps (testing, CI/CD, monitoring, release management, security, Bloc, offline storage, clean architecture). **Testnet only. Never mainnet. Never real funds.** The repo is a **monorepo**: the Flutter app (`apps/mobile`), a small NestJS SIWE API (`apps/api`), the Solidity contract (`contracts/`) and docs. The API has **no database** in the MVP: nonces are kept in memory (see section 11).

## 2. How we work (learning mode — important)
The developer wants to LEARN the concepts and the structure while building. For every stage in `PRD.md`:
1. **Explain first.** Before writing code, explain the concept in plain words (what it is, why it exists, how it fits in this app) in a few short paragraphs. Show the files/folders you are about to create and which layer each belongs to.
2. **Then build.** Implement the stage in small steps. Keep each commit small and focused, with a clear message.
3. **Explain what you wrote.** After each step, summarise what each new file does and how data flows through it (UI → Bloc → use case → repository → data source).
4. **Check understanding.** At the end of each stage ask 2–3 short questions (concept + code). Wait for answers. If an answer is wrong, explain again before moving on.
5. **Leave something for the developer.** At each stage pick one small piece (a use case, a state, a test) and ask the developer to write it, then review it.
6. Never skip ahead to the next stage without the developer saying "next".
7. If something is a trade-off or a choice, state the options briefly and recommend one with a reason.

## 3. Ground rules
- **Do not edit `pubspec.yaml`.** The developer adds packages by hand. If you need a package that is not in the list below, stop and ask, naming the package and why.
- Do not run `flutter pub add`, and do not run destructive commands (deleting folders, force pushes, resetting git) without asking.
- Never put secrets (RPC keys, project IDs, private keys, mnemonics) in committed code. Use `--dart-define` or flavor config files that are git-ignored, and tell the developer what to fill in.
- Be honest. If something does not work or is untested, say so. Do not claim a feature is done until it has run.
- Ask before adding anything not in the PRD.

## 4. Architecture decision
**Bloc + feature-first Clean Architecture.** This is the answer to "MVC or MVVM?":
- **MVC does not fit Flutter well.** Widgets are the view and also hold logic, and there is no natural "controller".
- **MVVM maps cleanly onto Bloc.** The widget is the View, the Bloc/Cubit is the ViewModel (holds UI state, reacts to events), and the repository/use cases are the Model layer. So we get MVVM behaviour automatically, with unidirectional data flow and easy testing.
- Clean Architecture adds the layering that matters for a blockchain app: the blockchain, wallet SDK and HTTP API are all *details* hidden behind repository interfaces, so they can be mocked in tests and swapped later.

### Layers (per feature)
- `presentation/` — pages, widgets, Bloc/Cubit (events, states). Depends on `domain` only.
- `domain/` — entities (plain Dart), repository **interfaces**, use cases. Pure Dart, no Flutter, no packages except `equatable`. Depends on nothing.
- `data/` — repository **implementations**, data sources (web3dart, Reown/WalletConnect, Dio, Hive), DTO/mapper classes. Depends on `domain`.

Dependency rule: `presentation → domain ← data`. Never import `data` from `presentation`.

### Repository layout (monorepo)
```
chain-board/
  apps/
    mobile/        # Flutter app (everything in sections 4-9 lives here)
    api/           # NestJS SIWE service (section 11)
  contracts/       # MessageBoard.sol (Solidity source, deployed via Remix/Hardhat)
  docs/            # RELEASE.md, PERFORMANCE.md, architecture notes
  .github/workflows/
  CLAUDE.md  PRD.md  README.md  .gitignore
```
Run Flutter commands from `apps/mobile/` and Node commands from `apps/api/`. Each app has its own dependency file (`pubspec.yaml`, `package.json`); there is no shared tooling to configure.

### Flutter app structure (paths relative to `apps/mobile/`)
```
lib/
  main_dev.dart / main_staging.dart / main_prod.dart   # one entry point per flavor
  bootstrap.dart                                        # error zones, DI, BlocObserver, runApp
  app/            # App widget, router (go_router), theme
  core/
    config/       # AppConfig per flavor (RPC URL, chainId, project IDs, API URL)
    di/           # get_it registration (manual, no codegen)
    error/        # Failure types
    result/       # Result<T> = Ok | Err
    security/     # secure storage, biometrics
    network/      # Dio client + certificate pinning
    storage/      # Hive local cache
    monitoring/   # CrashReporter, AnalyticsService, FeatureFlags (abstractions + Firebase impls)
    bloc/         # AppBlocObserver
  features/
    wallet/       # connect / disconnect, session state
    auth/         # SIWE login, JWT
    token/        # balance, ERC-20 send
    contract_board/  # MessageBoard contract read/write
    history/      # transaction history (cached offline)
      domain/  data/  presentation/   # same three layers in each feature
test/             # mirrors lib/
integration_test/
contracts/        # Solidity source (MessageBoard.sol) — not part of the Flutter build
docs/
.github/workflows/
```

## 5. Code conventions
- **Bloc:** one Bloc per feature screen/flow. Use `sealed` event and state classes, `Equatable`, and `on<Event>` handlers. Use a Cubit only for trivial UI state. Use `bloc_concurrency` transformers where needed (e.g. `droppable` for send-transaction so double taps do not send twice).
- **Errors:** repositories return `Result<T>` (`Ok`/`Err`) with a domain `Failure`. Data sources may throw; repositories catch and map. Blocs never see raw exceptions from SDKs.
- **State:** no business logic in widgets. Widgets only dispatch events and render state with `BlocBuilder`/`BlocListener`/`BlocSelector`.
- **DI:** `get_it`, registered manually in `core/di`. Blocs are provided to the widget tree with `BlocProvider`.
- **Navigation:** `go_router`.
- **No code generation** in this project (no freezed, no injectable, no build_runner) so every line stays readable while learning. Hive uses plain maps/JSON via adapters we write by hand.
- Lints: `flutter_lints` plus: prefer `const`, `final`, trailing commas, no `print` (use a logger/`debugPrint`).
- Naming: `snake_case` files, `PascalCase` classes, events as past-tense facts or requests (`WalletConnectRequested`), states as nouns (`WalletState`).

## 6. Packages (developer adds these by hand)
State/architecture: `flutter_bloc`, `bloc`, `bloc_concurrency`, `equatable`, `get_it`, `go_router`
Blockchain: `web3dart`, `reown_appkit` (WalletConnect), `convert`, `crypto`
Network: `dio`
Security: `flutter_secure_storage`, `local_auth`
Storage: `hive_ce`, `hive_ce_flutter`, `path_provider`
Monitoring: `firebase_core`, `firebase_crashlytics`, `firebase_analytics`, `firebase_remote_config`
Dev/test: `bloc_test`, `mocktail`, `flutter_test` (sdk), `integration_test` (sdk), `flutter_lints`

If a package's API differs from what you remember, read its current docs/changelog before coding against it. `reown_appkit`, `local_auth` and `web3dart` change between versions.

## 7. Security rules (non-negotiable)
- Private keys and mnemonics never leave the device and never go to our backend, logs, analytics or crash reports.
- Secrets/tokens live in `flutter_secure_storage` only, not Hive or SharedPreferences.
- Sending a transaction requires biometric confirmation (when the flag allows) and an explicit confirm screen showing recipient, amount and estimated fee.
- SIWE: the backend issues a one-time nonce; the app signs the SIWE message; the backend verifies the signature, checks nonce/domain/expiry, and returns a JWT.
- Certificate pinning applies to our own backend only (not to RPC providers or wallet relays).
- Validate all addresses (checksum) and amounts before building a transaction.

## 8. Quality bar
- `flutter analyze` must be clean.
- Every Bloc has `bloc_test` tests (success + failure paths). Every use case and repository has unit tests with mocks (`mocktail`). Key screens have widget tests. One integration test covers the main happy path using a fake wallet data source.
- Keep tests fast and deterministic: no real network or blockchain in unit/widget tests.
- Target: meaningful coverage of domain + Bloc layers, reported in CI. Do not chase a percentage with trivial tests.

## 9. Build, flavors and release
- Flavors: `dev`, `staging`, `prod` (Android `productFlavors` + iOS schemes/xcconfigs). Different app name, application ID suffix and `AppConfig` per flavor. "prod" still points at Sepolia.
- Run (from `apps/mobile/`): `flutter run --flavor dev -t lib/main_dev.dart`.
- Android release signing via a git-ignored `key.properties`; document steps in `docs/RELEASE.md`.
- CI (GitHub Actions): separate jobs per app with path filters, so the mobile job runs only when `apps/mobile/**` changes and the API job only when `apps/api/**` changes. Mobile job: format check, `flutter analyze`, `flutter test --coverage`, build a debug APK for `dev` (all with `working-directory: apps/mobile`). API job: install, lint, Jest tests, build. On tag, build a signed release for `prod` and attach it as an artifact.
- Document (do not automate) the Play Console staged rollout and how Remote Config feature flags are used to switch features on and off.

## 10. Git
- Feature branches off `main`, small commits, PR-style summaries even though we work solo.
- Never commit `google-services.json`, `GoogleService-Info.plist`, `key.properties`, keystores or `.env` files. Add them to `.gitignore` early and tell the developer which Firebase files they must add locally.

## 11. Backend (`apps/api`)
A small NestJS (TypeScript) service whose only job is SIWE login. Keep it minimal.
- The learning-mode rules in section 2 apply here too: explain the concept (nonce, signature verification, JWT) before writing code.
- **Do not edit `package.json` dependencies.** The developer installs them by hand. Expected: `@nestjs/*`, `@nestjs/jwt`, `siwe`, `ethers`, `class-validator`, `class-transformer`, `@nestjs/throttler` (optional), `jest`, `supertest`. Ask before adding anything else.
- **No database, no ORM.** Nonces live in an in-memory `Map` inside the Node process (RAM only, not disk). Put it behind a `NonceStore` interface (`issue(address?) -> nonce`, `consume(nonce) -> boolean`) with an `InMemoryNonceStore` implementation, so Postgres or Redis could replace it later without touching controllers or services.
- Nonce rules: cryptographically random, single use, 5-minute expiry, deleted when consumed, expired entries swept on a timer. Document that in-memory means: lost on restart, works for a single instance only.
- No users table. Identity is the wallet address, stored in the JWT `sub` claim (lower-cased/checksummed consistently).
- Endpoints: `POST /auth/nonce`, `POST /auth/verify`, `GET /me` (JWT guard). Verify must check signature, nonce, domain, chainId and expiry/not-before.
- JWT: signed with a secret from the environment, short expiry (e.g. 1 hour).
- Config via environment variables (`PORT`, `JWT_SECRET`, `SIWE_DOMAIN`, `ALLOWED_CHAIN_ID`). Commit `.env.example`, never `.env`.
- Tests: Jest unit tests for the nonce store (expiry, single use) and the auth service (valid/invalid signature, reused nonce, wrong domain); one supertest e2e test of the login flow with a test wallet.
- Local dev networking: Android emulator reaches the host at `http://10.0.2.2:3000`; a real phone needs the laptop's LAN IP or a tunnel; Android debug builds need cleartext HTTP allowed for this dev URL only, and iOS needs a dev-only ATS exception. Never ship those exceptions in staging/prod.
- Certificate pinning (section 7) applies to the staging/prod API URL only, not to local dev.

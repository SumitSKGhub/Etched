# etched API

Tiny NestJS service whose only job is **Sign-In with Ethereum (SIWE)** for the
etched app. Testnet only (Sepolia). No database.

## Endpoints

| Endpoint | Auth | What it does |
|---|---|---|
| `POST /auth/nonce` | none, rate limited | Returns `{ nonce, expiresAt }`. Nonce is random, single use, valid 5 minutes. |
| `POST /auth/verify` | none | Body `{ message, signature }`. Checks the signature, nonce, domain, chainId and expiry. Returns `{ token }` (JWT, 1 hour, `sub` = wallet address). |
| `GET /me` | `Authorization: Bearer <jwt>` | Returns `{ address }`. |

Errors: bad input is `400`; anything that fails verification (wrong signer,
reused or expired nonce, wrong domain or chain, expired message) is `401`.

## Run

```bash
cp .env.example .env     # then set JWT_SECRET (openssl rand -hex 32)
npm install --legacy-peer-deps
npm run start:dev
```

Config comes from environment variables: `PORT`, `JWT_SECRET` (32+ chars),
`SIWE_DOMAIN`, `ALLOWED_CHAIN_ID` (default 11155111; mainnet `1` is refused).
`.env` is git-ignored, never commit it.

Reaching it from the app: Android emulator `http://10.0.2.2:3000`; a real phone
needs the laptop's LAN IP or a tunnel.

## Tests

```bash
npm test            # unit: nonce store, auth service
npm run test:e2e    # full login with a test wallet
npm run lint
```

## Nonce storage: in memory, on purpose

Nonces live in a `Map` inside the Node process (RAM only). Consequences:

- **Restart wipes them.** The user simply requests a new nonce.
- **One instance only.** A second instance would not share the Map, so a
  nonce issued by one would be unknown to the other.
- Capped at 10,000 entries (oldest dropped) so a flood cannot exhaust memory;
  expired entries are swept every minute.

Everything goes through the `NonceStore` interface
(`issue(address?)`, `consume(nonce)`), so Redis or Postgres can replace
`InMemoryNonceStore` by changing one line in `auth.module.ts`.

## Not covered (known)

Smart-contract wallets (EIP-1271) are not supported: signatures must be plain
65-byte EOA signatures, which is what MetaMask produces.

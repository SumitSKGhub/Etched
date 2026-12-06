/** Settings read once from environment variables at startup. */
export interface AppConfig {
  port: number;
  /** HMAC secret used to sign JWTs. Never commit it. */
  jwtSecret: string;
  /** Domain the SIWE message must name, e.g. "localhost" or "api.example.com". */
  siweDomain: string;
  /** The only chain a SIWE message may be bound to. */
  allowedChainId: number;
  jwtExpiresInSeconds: number;
}

/** Injection token for [AppConfig]. */
export const APP_CONFIG = Symbol('APP_CONFIG');

const SEPOLIA = 11155111;

export function loadConfig(
  env: Record<string, string | undefined> = process.env,
): AppConfig {
  const jwtSecret = env.JWT_SECRET ?? '';
  if (jwtSecret.length < 32) {
    throw new Error('JWT_SECRET must be set and at least 32 characters long');
  }

  const siweDomain = env.SIWE_DOMAIN ?? '';
  if (siweDomain.length === 0) {
    throw new Error('SIWE_DOMAIN must be set (e.g. "localhost")');
  }

  const allowedChainId = Number(env.ALLOWED_CHAIN_ID ?? SEPOLIA);
  if (!Number.isInteger(allowedChainId) || allowedChainId <= 0) {
    throw new Error('ALLOWED_CHAIN_ID must be a positive integer');
  }
  // This project is testnet only. Refuse mainnet outright.
  if (allowedChainId === 1) {
    throw new Error('ALLOWED_CHAIN_ID=1 (mainnet) is not allowed: testnet only');
  }

  const port = Number(env.PORT ?? 3000);
  if (!Number.isInteger(port) || port <= 0) {
    throw new Error('PORT must be a positive integer');
  }

  return {
    port,
    jwtSecret,
    siweDomain,
    allowedChainId,
    jwtExpiresInSeconds: 60 * 60,
  };
}

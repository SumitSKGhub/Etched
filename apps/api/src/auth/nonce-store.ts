/** Injection token for [NonceStore]. */
export const NONCE_STORE = Symbol('NONCE_STORE');

/** How long a nonce stays valid after it is issued. */
export const NONCE_TTL_MS = 5 * 60 * 1000;

/**
 * Remembers issued login nonces. The methods are async so a database or
 * Redis implementation can replace the in-memory one without touching callers.
 */
export interface NonceStore {
  /** Creates, stores and returns a fresh random nonce. */
  issue(address?: string): Promise<string>;

  /**
   * Uses up [nonce]. Returns true only if it was issued by this store, has not
   * expired and has not been used before. A nonce can never succeed twice.
   */
  consume(nonce: string): Promise<boolean>;
}

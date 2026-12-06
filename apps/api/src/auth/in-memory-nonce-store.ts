import { Injectable, OnModuleDestroy } from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { NONCE_TTL_MS, NonceStore } from './nonce-store.js';

interface Entry {
  expiresAt: number;
  /** Who asked for it, if known. Kept for a future binding/audit feature. */
  address?: string;
}

/**
 * Nonces in a plain Map, i.e. in this process's RAM.
 *
 * Consequences, accepted on purpose for the MVP:
 * - a restart forgets every nonce (the user just requests a new one);
 * - it only works with ONE running instance, because two instances would not
 *   share the Map.
 */
@Injectable()
export class InMemoryNonceStore implements NonceStore, OnModuleDestroy {
  /** Upper bound so a flood of /auth/nonce calls cannot exhaust memory. */
  static readonly maxEntries = 10_000;

  private readonly entries = new Map<string, Entry>();
  private readonly sweeper: NodeJS.Timeout;

  constructor(
    private readonly ttlMs: number = NONCE_TTL_MS,
    private readonly now: () => number = Date.now,
    sweepIntervalMs: number = 60_000,
  ) {
    this.sweeper = setInterval(() => this.sweep(), sweepIntervalMs);
    // Do not keep the process alive just for the sweeper.
    this.sweeper.unref();
  }

  async issue(address?: string): Promise<string> {
    if (this.entries.size >= InMemoryNonceStore.maxEntries) {
      this.sweep();
      if (this.entries.size >= InMemoryNonceStore.maxEntries) {
        // Still full: drop the oldest (Map keeps insertion order).
        const oldest = this.entries.keys().next().value;
        if (oldest !== undefined) this.entries.delete(oldest);
      }
    }

    // 128 bits from the OS CSPRNG, hex = alphanumeric as SIWE requires.
    const nonce = randomBytes(16).toString('hex');
    this.entries.set(nonce, { expiresAt: this.now() + this.ttlMs, address });
    return nonce;
  }

  async consume(nonce: string): Promise<boolean> {
    const entry = this.entries.get(nonce);
    if (!entry) return false;
    // Delete first: whatever happens next, this nonce is spent.
    this.entries.delete(nonce);
    return entry.expiresAt > this.now();
  }

  /** Removes expired entries. Runs on a timer; public for tests. */
  sweep(): void {
    const now = this.now();
    for (const [nonce, entry] of this.entries) {
      if (entry.expiresAt <= now) this.entries.delete(nonce);
    }
  }

  /** Number of stored nonces (for tests and diagnostics). */
  get size(): number {
    return this.entries.size;
  }

  onModuleDestroy(): void {
    clearInterval(this.sweeper);
  }
}

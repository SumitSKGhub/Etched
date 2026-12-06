import { InMemoryNonceStore } from './in-memory-nonce-store.js';

describe('InMemoryNonceStore', () => {
  let time: number;
  let store: InMemoryNonceStore;

  beforeEach(() => {
    time = 1_000_000;
    // sweep interval huge so only explicit sweep() runs in tests
    store = new InMemoryNonceStore(5 * 60_000, () => time, 3_600_000);
  });

  afterEach(() => store.onModuleDestroy());

  it('issues alphanumeric nonces of at least 8 chars (SIWE rule)', async () => {
    const nonce = await store.issue();
    expect(nonce).toMatch(/^[a-zA-Z0-9]{8,}$/);
  });

  it('issues different nonces every time', async () => {
    const nonces = new Set(await Promise.all([1, 2, 3, 4, 5].map(() => store.issue())));
    expect(nonces.size).toBe(5);
  });

  it('accepts a fresh nonce once', async () => {
    const nonce = await store.issue();
    expect(await store.consume(nonce)).toBe(true);
  });

  it('rejects the same nonce the second time (single use)', async () => {
    const nonce = await store.issue();
    await store.consume(nonce);
    expect(await store.consume(nonce)).toBe(false);
  });

  it('rejects a nonce it never issued', async () => {
    expect(await store.consume('neverissued123')).toBe(false);
  });

  it('accepts just before expiry and rejects at expiry', async () => {
    const early = await store.issue();
    const late = await store.issue();

    time += 5 * 60_000 - 1;
    expect(await store.consume(early)).toBe(true);

    time += 1;
    expect(await store.consume(late)).toBe(false);
  });

  it('an expired nonce is also deleted when consumed', async () => {
    const nonce = await store.issue();
    time += 6 * 60_000;
    await store.consume(nonce);
    expect(store.size).toBe(0);
  });

  it('sweep removes only expired entries', async () => {
    await store.issue();
    time += 4 * 60_000;
    const fresh = await store.issue();
    time += 2 * 60_000; // first is 6 min old, second 2 min old

    store.sweep();

    expect(store.size).toBe(1);
    expect(await store.consume(fresh)).toBe(true);
  });

  it('never grows past maxEntries (drops the oldest)', async () => {
    const small = InMemoryNonceStore as unknown as { maxEntries: number };
    const original = small.maxEntries;
    Object.defineProperty(InMemoryNonceStore, 'maxEntries', { value: 3, configurable: true });
    try {
      const first = await store.issue();
      await store.issue();
      await store.issue();
      await store.issue();

      expect(store.size).toBe(3);
      expect(await store.consume(first)).toBe(false);
    } finally {
      Object.defineProperty(InMemoryNonceStore, 'maxEntries', { value: original, configurable: true });
    }
  });
});

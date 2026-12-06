import { BadRequestException, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Wallet } from 'ethers';
import { SiweMessage } from 'siwe';
import type { AppConfig } from '../config/app-config.js';
import { AuthService } from './auth.service.js';
import { InMemoryNonceStore } from './in-memory-nonce-store.js';

const config: AppConfig = {
  port: 3000,
  jwtSecret: 'x'.repeat(40),
  siweDomain: 'localhost',
  allowedChainId: 11155111,
  jwtExpiresInSeconds: 3600,
};

describe('AuthService', () => {
  let store: InMemoryNonceStore;
  let jwt: JwtService;
  let service: AuthService;
  let wallet: Wallet;

  beforeEach(() => {
    store = new InMemoryNonceStore();
    jwt = new JwtService({ secret: config.jwtSecret, signOptions: { expiresIn: 3600 } });
    service = new AuthService(store, config, jwt);
    wallet = Wallet.createRandom() as unknown as Wallet;
  });

  afterEach(() => store.onModuleDestroy());

  /** Builds a message the way the app would, then signs it. */
  async function signed(
    overrides: Partial<SiweMessage> = {},
    signer: { signMessage(m: string): Promise<string> } = wallet,
  ) {
    const nonce = overrides.nonce ?? (await service.issueNonce()).nonce;
    const message = new SiweMessage({
      domain: 'localhost',
      address: wallet.address,
      statement: 'Sign in to Etched',
      uri: 'http://localhost',
      version: '1',
      chainId: 11155111,
      nonce,
      issuedAt: new Date().toISOString(),
      expirationTime: new Date(Date.now() + 60_000).toISOString(),
      ...overrides,
    }).prepareMessage();
    return { message, signature: await signer.signMessage(message) };
  }

  it('valid login returns a JWT whose sub is the wallet address', async () => {
    const { message, signature } = await signed();

    const { token } = await service.verify(message, signature);

    const payload = await jwt.verifyAsync<{ sub: string }>(token);
    expect(payload.sub).toBe(wallet.address);
  });

  it('rejects a signature from a different wallet', async () => {
    const other = Wallet.createRandom() as unknown as Wallet;
    const { message, signature } = await signed({}, other);

    await expect(service.verify(message, signature)).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
  });

  it('rejects a reused nonce (replay)', async () => {
    const { message, signature } = await signed();
    await service.verify(message, signature);

    await expect(service.verify(message, signature)).rejects.toThrow(/nonce/i);
  });

  it('rejects a nonce the server never issued', async () => {
    const { message, signature } = await signed({ nonce: 'madeupnonce12345' });

    await expect(service.verify(message, signature)).rejects.toThrow(/nonce/i);
  });

  it('rejects the wrong domain', async () => {
    const { message, signature } = await signed({ domain: 'evil.example.com' });

    await expect(service.verify(message, signature)).rejects.toThrow(/domain/i);
  });

  it('rejects the wrong chain (mainnet)', async () => {
    const { message, signature } = await signed({ chainId: 1 });

    await expect(service.verify(message, signature)).rejects.toThrow(/chain/i);
  });

  it('rejects an expired message', async () => {
    const { message, signature } = await signed({
      expirationTime: new Date(Date.now() - 1000).toISOString(),
    });

    await expect(service.verify(message, signature)).rejects.toThrow(/expired/i);
  });

  it('rejects a message without an expiration time', async () => {
    const { message, signature } = await signed({ expirationTime: undefined });

    await expect(service.verify(message, signature)).rejects.toThrow(/expiration/i);
  });

  it('rejects a message that is not valid yet (notBefore)', async () => {
    const { message, signature } = await signed({
      notBefore: new Date(Date.now() + 30_000).toISOString(),
    });

    await expect(service.verify(message, signature)).rejects.toThrow(/not valid yet/i);
  });

  it('rejects garbage as a bad request', async () => {
    await expect(service.verify('not a siwe message', '0x00')).rejects.toBeInstanceOf(
      BadRequestException,
    );
  });

  it('a failed verification does NOT burn the nonce', async () => {
    const issued = (await service.issueNonce()).nonce;
    const other = Wallet.createRandom() as unknown as Wallet;
    const bad = await signed({ nonce: issued }, other);
    await expect(service.verify(bad.message, bad.signature)).rejects.toBeDefined();

    const good = await signed({ nonce: issued });
    await expect(service.verify(good.message, good.signature)).resolves.toHaveProperty('token');
  });

  it('only one of two parallel logins with the same nonce succeeds', async () => {
    const { message, signature } = await signed();

    const results = await Promise.allSettled([
      service.verify(message, signature),
      service.verify(message, signature),
    ]);

    expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);
  });
});

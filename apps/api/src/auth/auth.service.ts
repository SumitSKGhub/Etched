import {
  BadRequestException,
  Inject,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { SiweMessage } from 'siwe';
import { APP_CONFIG, type AppConfig } from '../config/app-config.js';
import { NONCE_STORE, NONCE_TTL_MS, type NonceStore } from './nonce-store.js';

@Injectable()
export class AuthService {
  constructor(
    @Inject(NONCE_STORE) private readonly nonces: NonceStore,
    @Inject(APP_CONFIG) private readonly config: AppConfig,
    private readonly jwt: JwtService,
  ) {}

  /** Step 1 of login: hand out a one-time nonce. */
  async issueNonce(): Promise<{ nonce: string; expiresAt: string }> {
    const nonce = await this.nonces.issue();
    return {
      nonce,
      expiresAt: new Date(Date.now() + NONCE_TTL_MS).toISOString(),
    };
  }

  /**
   * Step 2 of login: check the signed message and, if everything holds,
   * return a JWT whose `sub` is the wallet address.
   */
  async verify(message: string, signature: string): Promise<{ token: string }> {
    let siwe: SiweMessage;
    try {
      siwe = new SiweMessage(message);
    } catch {
      throw new BadRequestException('Malformed SIWE message');
    }

    if (!siwe.expirationTime) {
      throw new UnauthorizedException('Message must have an expiration time');
    }
    if (siwe.chainId !== this.config.allowedChainId) {
      throw new UnauthorizedException('Wrong chain');
    }

    // Checks: signature recovers to the message's address, domain matches,
    // not expired, not before. (Nonce is checked below, against our store.)
    let failure: string | undefined;
    try {
      const result = await siwe.verify(
        { signature, domain: this.config.siweDomain },
        { suppressExceptions: true },
      );
      if (!result.success) failure = result.error?.type ?? 'Invalid message';
    } catch {
      failure = 'Invalid signature';
    }
    if (failure !== undefined) throw new UnauthorizedException(failure);

    // Last: spend the nonce. Only a fully valid login burns it, and a nonce
    // can be spent once, so a replayed message fails here.
    if (!(await this.nonces.consume(siwe.nonce))) {
      throw new UnauthorizedException('Invalid or expired nonce');
    }

    const token = await this.jwt.signAsync({ sub: siwe.address });
    return { token };
  }
}

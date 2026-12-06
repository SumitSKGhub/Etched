import { Module } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { ThrottlerModule } from '@nestjs/throttler';
import { APP_CONFIG, type AppConfig } from '../config/app-config.js';
import { AuthController } from './auth.controller.js';
import { AuthService } from './auth.service.js';
import { InMemoryNonceStore } from './in-memory-nonce-store.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';
import { NONCE_STORE } from './nonce-store.js';

@Module({
  imports: [
    JwtModule.registerAsync({
      inject: [APP_CONFIG],
      useFactory: (config: AppConfig) => ({
        secret: config.jwtSecret,
        signOptions: { expiresIn: config.jwtExpiresInSeconds },
      }),
    }),
    // 30 calls per minute per client, applied where ThrottlerGuard is used.
    ThrottlerModule.forRoot([{ ttl: 60_000, limit: 30 }]),
  ],
  controllers: [AuthController],
  providers: [
    AuthService,
    JwtAuthGuard,
    // Swap this one line for a Postgres/Redis store later.
    { provide: NONCE_STORE, useFactory: () => new InMemoryNonceStore() },
  ],
})
export class AuthModule {}

import { Module } from '@nestjs/common';
import { AuthModule } from './auth/auth.module.js';
import { ConfigModule } from './config/config.module.js';

@Module({
  imports: [ConfigModule, AuthModule],
})
export class AppModule {}

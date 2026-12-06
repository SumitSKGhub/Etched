import {
  Body,
  Controller,
  Get,
  HttpCode,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ThrottlerGuard } from '@nestjs/throttler';
import { AuthService } from './auth.service.js';
import { VerifyDto } from './dto/verify.dto.js';
import { type AuthedRequest, JwtAuthGuard } from './jwt-auth.guard.js';

@Controller()
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  /** Rate limited: anyone can call it, so cap how fast. */
  @Post('auth/nonce')
  @HttpCode(200)
  @UseGuards(ThrottlerGuard)
  nonce() {
    return this.auth.issueNonce();
  }

  @Post('auth/verify')
  @HttpCode(200)
  verify(@Body() body: VerifyDto) {
    return this.auth.verify(body.message, body.signature);
  }

  @Get('me')
  @UseGuards(JwtAuthGuard)
  me(@Req() req: AuthedRequest) {
    return { address: req.user.address };
  }
}

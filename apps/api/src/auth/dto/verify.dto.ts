import { IsNotEmpty, IsString, Matches, MaxLength } from 'class-validator';

export class VerifyDto {
  /** The full EIP-4361 message text the wallet signed. */
  @IsString()
  @IsNotEmpty()
  @MaxLength(2000)
  message!: string;

  /** 65-byte secp256k1 signature, 0x-hex (what personal_sign returns). */
  @IsString()
  @Matches(/^0x[0-9a-fA-F]{130}$/, { message: 'signature must be 65 bytes of 0x-hex' })
  signature!: string;
}

import { INestApplication, ValidationPipe } from '@nestjs/common';

/** Settings shared by main.ts and the e2e tests. */
export function configureApp(app: INestApplication): void {
  // whitelist: strip unknown fields; forbidNonWhitelisted: reject them.
  app.useGlobalPipes(
    new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true }),
  );
}

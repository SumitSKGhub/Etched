import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module.js';
import { configureApp } from './app.setup.js';
import { loadConfig } from './config/app-config.js';

// Load apps/api/.env if present (git-ignored). Real env vars still win.
try {
  process.loadEnvFile();
} catch {
  // no .env file: fine, variables may come from the environment
}

async function bootstrap() {
  const { port } = loadConfig(); // fail fast with a clear message
  const app = await NestFactory.create(AppModule);
  configureApp(app);
  await app.listen(port);
}
await bootstrap();

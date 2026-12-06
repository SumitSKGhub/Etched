import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { Wallet } from 'ethers';
import { SiweMessage } from 'siwe';
import request from 'supertest';
import { App } from 'supertest/types.js';
import { AppModule } from '../src/app.module.js';
import { configureApp } from '../src/app.setup.js';

describe('SIWE login (e2e)', () => {
  let app: INestApplication<App>;
  const wallet = Wallet.createRandom();

  beforeAll(async () => {
    process.env.JWT_SECRET = 'e2e-secret-'.padEnd(40, 'x');
    process.env.SIWE_DOMAIN = 'localhost';
    process.env.ALLOWED_CHAIN_ID = '11155111';

    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = moduleRef.createNestApplication();
    configureApp(app);
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  async function login() {
    const { body } = await request(app.getHttpServer()).post('/auth/nonce').expect(200);
    const message = new SiweMessage({
      domain: 'localhost',
      address: wallet.address,
      statement: 'Sign in to Etched',
      uri: 'http://localhost',
      version: '1',
      chainId: 11155111,
      nonce: body.nonce,
      issuedAt: new Date().toISOString(),
      expirationTime: new Date(Date.now() + 60_000).toISOString(),
    }).prepareMessage();
    return { message, signature: await wallet.signMessage(message) };
  }

  it('full flow: nonce -> sign -> verify -> /me', async () => {
    const { message, signature } = await login();

    const verify = await request(app.getHttpServer())
      .post('/auth/verify')
      .send({ message, signature })
      .expect(200);
    expect(verify.body.token).toEqual(expect.any(String));

    const me = await request(app.getHttpServer())
      .get('/me')
      .set('Authorization', `Bearer ${verify.body.token}`)
      .expect(200);
    expect(me.body).toEqual({ address: wallet.address });
  });

  it('replaying the same login is rejected with 401', async () => {
    const { message, signature } = await login();
    await request(app.getHttpServer()).post('/auth/verify').send({ message, signature }).expect(200);

    await request(app.getHttpServer()).post('/auth/verify').send({ message, signature }).expect(401);
  });

  it('a signature from another wallet is rejected with 401', async () => {
    const { message } = await login();
    const forged = await Wallet.createRandom().signMessage(message);

    await request(app.getHttpServer())
      .post('/auth/verify')
      .send({ message, signature: forged })
      .expect(401);
  });

  it('malformed body is a 400', async () => {
    await request(app.getHttpServer())
      .post('/auth/verify')
      .send({ message: 'x', signature: 'not-hex' })
      .expect(400);
  });

  it('unknown extra fields are a 400', async () => {
    const { message, signature } = await login();
    await request(app.getHttpServer())
      .post('/auth/verify')
      .send({ message, signature, admin: true })
      .expect(400);
  });

  it('/me without a token is 401', async () => {
    await request(app.getHttpServer()).get('/me').expect(401);
  });

  it('/me with a garbage token is 401', async () => {
    await request(app.getHttpServer())
      .get('/me')
      .set('Authorization', 'Bearer not.a.jwt')
      .expect(401);
  });
});

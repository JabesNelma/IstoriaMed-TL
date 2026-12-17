import { INestApplication } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import request from 'supertest';
import {
  auth,
  createTestApp,
  resetDatabase,
  TEST_PASSWORD,
} from './helpers';

describe('Auth & public registration', () => {
  let app: INestApplication;
  let prisma: PrismaClient;

  beforeAll(async () => {
    const setup = await createTestApp();
    app = setup.app;
    prisma = setup.prisma;
  });

  afterAll(async () => {
    await prisma.$disconnect();
    await app.close();
  });

  beforeEach(async () => {
    await resetDatabase(prisma);
  });

  it('GET /health is public and reports database up', async () => {
    const res = await request(app.getHttpServer()).get('/health').expect(200);
    expect(res.body.status).toBe('ok');
    expect(res.body.database).toBe('up');
  });

  it('public register always creates PATIENT role + patient profile', async () => {
    const res = await request(app.getHttpServer())
      .post('/auth/register')
      .send({
        email: 'Maria@Example.com',
        username: 'Maria01',
        password: 'SecretPass123',
        fullName: 'Maria Soares',
        birthDate: '1995-04-12',
        phone: '70000000',
      })
      .expect(201);

    expect(res.body.user.role).toBe('PATIENT');
    expect(res.body.accessToken).toBeTruthy();
    expect(res.body.refreshToken).toBeTruthy();

    const patient = await prisma.patient.findUnique({
      where: { userId: res.body.user.id },
    });
    expect(patient).not.toBeNull();
    expect(patient?.birthYear).toBe(1995);

    const me = await request(app.getHttpServer())
      .get('/auth/me')
      .set(auth(res.body.accessToken))
      .expect(200);
    expect(me.body.role).toBe('PATIENT');
    expect(me.body.patient.id).toBe(patient?.id);

    const profile = await request(app.getHttpServer())
      .get('/patients/me')
      .set(auth(res.body.accessToken))
      .expect(200);
    expect(profile.body.fullName).toBe('Maria Soares');
  });

  it('public register rejects non-whitelisted role field (no staff self-registration)', async () => {
    await request(app.getHttpServer())
      .post('/auth/register')
      .send({
        email: 'evil@example.com',
        username: 'eviluser',
        password: 'SecretPass123',
        fullName: 'Evil',
        role: 'SUPER_ADMIN',
      })
      .expect(400);
    const count = await prisma.user.count();
    expect(count).toBe(0);
  });

  it('login works with email and username, refresh rotates token', async () => {
    const registered = await request(app.getHttpServer())
      .post('/auth/register')
      .send({
        email: 'login@example.com',
        username: 'loginuser',
        password: 'SecretPass123',
        fullName: 'Login User',
      })
      .expect(201);

    const byUsername = await request(app.getHttpServer())
      .post('/auth/login')
      .send({ identifier: 'loginuser', password: 'SecretPass123' })
      .expect(200);
    expect(byUsername.body.accessToken).toBeTruthy();

    const byEmail = await request(app.getHttpServer())
      .post('/auth/login')
      .send({ identifier: 'LOGIN@example.com', password: 'SecretPass123' })
      .expect(200);
    expect(byEmail.body.user.id).toBe(registered.body.user.id);

    await request(app.getHttpServer())
      .post('/auth/login')
      .send({ identifier: 'loginuser', password: 'wrong-password' })
      .expect(401);

    const refreshed = await request(app.getHttpServer())
      .post('/auth/refresh')
      .send({ refreshToken: byUsername.body.refreshToken })
      .expect(200);
    expect(refreshed.body.refreshToken).not.toBe(byUsername.body.refreshToken);

    await request(app.getHttpServer())
      .post('/auth/refresh')
      .send({ refreshToken: byUsername.body.refreshToken })
      .expect(401);
  });

  it('requires authentication for protected endpoints', async () => {
    await request(app.getHttpServer()).get('/auth/me').expect(401);
    await request(app.getHttpServer()).get('/patients').expect(401);
  });

  it('logout revokes refresh token', async () => {
    const registered = await request(app.getHttpServer())
      .post('/auth/register')
      .send({
        email: 'logout@example.com',
        username: 'logoutuser',
        password: 'SecretPass123',
        fullName: 'Logout User',
      })
      .expect(201);
    await request(app.getHttpServer())
      .post('/auth/logout')
      .set(auth(registered.body.accessToken))
      .send({ refreshToken: registered.body.refreshToken })
      .expect(200);
    await request(app.getHttpServer())
      .post('/auth/refresh')
      .send({ refreshToken: registered.body.refreshToken })
      .expect(401);
  });
});

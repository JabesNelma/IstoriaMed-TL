import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { PrismaClient, Role } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import request from 'supertest';
import { AppModule } from '../src/app.module';

export const TEST_PASSWORD = 'Password123!';

export async function createTestApp(): Promise<{
  app: INestApplication;
  prisma: PrismaClient;
}> {
  const moduleRef = await Test.createTestingModule({
    imports: [AppModule],
  }).compile();
  const app = moduleRef.createNestApplication();
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );
  await app.init();
  const prisma = new PrismaClient();
  return { app, prisma };
}

export async function resetDatabase(prisma: PrismaClient): Promise<void> {
  await prisma.$executeRawUnsafe(
    'TRUNCATE TABLE "AuditLog", "Notification", "Prescription", "MedicalRecord", "DoctorSchedule", "MedicineStock", "RefreshToken", "Patient", "User", "Facility" RESTART IDENTITY CASCADE',
  );
}

export async function createFacility(
  prisma: PrismaClient,
  name: string,
  code: string,
) {
  return prisma.facility.create({
    data: { name, code, municipality: 'Dili' },
  });
}

export async function createUser(
  prisma: PrismaClient,
  options: {
    email: string;
    username: string;
    fullName?: string;
    role: Role;
    facilityId?: string | null;
    password?: string;
  },
) {
  const passwordHash = await bcrypt.hash(
    options.password ?? TEST_PASSWORD,
    4,
  );
  return prisma.user.create({
    data: {
      email: options.email.toLowerCase(),
      username: options.username.toLowerCase(),
      passwordHash,
      fullName: options.fullName ?? options.username,
      role: options.role,
      facilityId: options.facilityId ?? null,
    },
  });
}

export async function login(
  app: INestApplication,
  identifier: string,
  password = TEST_PASSWORD,
): Promise<{
  accessToken: string;
  refreshToken: string;
  user: { id: string; role: Role; facilityId: string | null };
}> {
  const res = await request(app.getHttpServer())
    .post('/auth/login')
    .send({ identifier, password })
    .expect(200);
  return res.body;
}

export function auth(token: string) {
  return { Authorization: `Bearer ${token}` };
}

export async function createUserWithLogin(
  app: INestApplication,
  prisma: PrismaClient,
  options: Parameters<typeof createUser>[1],
) {
  const user = await createUser(prisma, options);
  const tokens = await login(app, options.username);
  return {
    user,
    accessToken: tokens.accessToken,
    refreshToken: tokens.refreshToken,
  };
}

export async function createPatientForUser(
  prisma: PrismaClient,
  userId: string,
  facilityId: string | null,
  fullName = 'Patient User',
) {
  return prisma.patient.create({
    data: {
      userId,
      facilityId,
      fullName,
      birthDate: new Date(Date.UTC(1990, 0, 1)),
      birthYear: 1990,
    },
  });
}

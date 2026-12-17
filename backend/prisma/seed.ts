import 'dotenv/config';
import { PrismaClient, Role } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

const BCRYPT_ROUNDS = 12;

function envValue(...names: string[]): string | undefined {
  for (const name of names) {
    const value = process.env[name]?.trim();
    if (value) return value;
  }
  return undefined;
}

function requiredEnv(label: string, ...names: string[]): string {
  const value = envValue(...names);
  if (!value) {
    throw new Error(
      `Missing required env ${names[0]} (${label}). Configure it before running the seed (see backend/.env.example).`,
    );
  }
  return value;
}

async function upsertUser(input: {
  email: string;
  username: string;
  passwordHash: string;
  fullName: string;
  role: Role;
  facilityId?: string | null;
  medicalLicenseNo?: string | null;
}) {
  const email = input.email.toLowerCase();
  const username = input.username.toLowerCase();
  const existing = await prisma.user.findFirst({
    where: { OR: [{ email }, { username }] },
  });
  if (existing) {
    await prisma.user.update({
      where: { id: existing.id },
      data: {
        email,
        username,
        fullName: input.fullName,
        passwordHash: input.passwordHash,
        role: input.role,
        facilityId: input.facilityId ?? null,
        medicalLicenseNo: input.medicalLicenseNo ?? null,
        isActive: true,
        deletedAt: null,
        syncVersion: { increment: 1 },
      },
    });
    console.log(`User updated: ${email} (${input.role})`);
    return existing.id;
  }
  const created = await prisma.user.create({
    data: {
      email,
      username,
      passwordHash: input.passwordHash,
      fullName: input.fullName,
      role: input.role,
      facilityId: input.facilityId ?? null,
      medicalLicenseNo: input.medicalLicenseNo ?? null,
    },
  });
  console.log(`User created: ${email} (${input.role})`);
  return created.id;
}

async function seedSuperAdmin() {
  const email = requiredEnv('super admin email', 'SUPER_ADMIN_EMAIL').toLowerCase();
  const username = requiredEnv('super admin username', 'SUPER_ADMIN_USERNAME').toLowerCase();
  const password = requiredEnv('super admin password', 'SUPER_ADMIN_PASSWORD');
  const fullName =
    envValue('SUPER_ADMIN_NAME') ?? 'Super Admin IstoriaMed';
  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);

  return upsertUser({
    email,
    username,
    passwordHash,
    fullName,
    role: Role.SUPER_ADMIN,
  });
}

async function ensureFacility() {
  const name =
    envValue('SEED_FACILITY_NAME', 'SEED_DEV_FACILITY_NAME') ??
    'Hospital Nasional Guido Valadares';
  const code = (
    envValue('SEED_FACILITY_CODE', 'SEED_DEV_FACILITY_CODE') ?? 'HNGV'
  ).toUpperCase();
  const municipality =
    envValue('SEED_FACILITY_MUNICIPALITY') ?? 'Dili';
  const address =
    envValue('SEED_FACILITY_ADDRESS') ?? 'Rua de Fatu Naba, Dili';
  const phone = envValue('SEED_FACILITY_PHONE') ?? '+670 331 1000';

  const existing = await prisma.facility.findUnique({ where: { code } });
  if (existing) {
    const facility = await prisma.facility.update({
      where: { id: existing.id },
      data: {
        name,
        municipality,
        address,
        phone,
        deletedAt: null,
        syncVersion: { increment: 1 },
      },
    });
    console.log(`Facility updated: ${code}`);
    return facility;
  }
  const facility = await prisma.facility.create({
    data: { name, code, municipality, address, phone },
  });
  console.log(`Facility created: ${code}`);
  return facility;
}

async function seedStaff() {
  const enabled =
    (envValue('SEED_STAFF', 'SEED_DEV_STAFF') ?? 'false') === 'true';
  if (!enabled) {
    console.log('SEED_STAFF is not true; skipping staff seed.');
    return;
  }
  const password = requiredEnv(
    'staff seed password',
    'SEED_STAFF_PASSWORD',
    'SEED_DEV_STAFF_PASSWORD',
  );
  const facility = await ensureFacility();
  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);

  const staff = [
    {
      role: Role.HOSPITAL_ADMIN,
      email: envValue('SEED_ADMIN_EMAIL') ?? 'admin.rs@istoriamed.tl',
      username: envValue('SEED_ADMIN_USERNAME') ?? 'adminrs',
      fullName: envValue('SEED_ADMIN_NAME') ?? 'Maria da Costa',
      medicalLicenseNo: null,
    },
    {
      role: Role.DOCTOR,
      email: envValue('SEED_DOCTOR_EMAIL') ?? 'doctor@istoriamed.tl',
      username: envValue('SEED_DOCTOR_USERNAME') ?? 'doctor',
      fullName: envValue('SEED_DOCTOR_NAME') ?? 'Dr. José Maria Belo',
      medicalLicenseNo:
        envValue('SEED_DOCTOR_LICENSE') ?? 'MED-2024-001',
    },
    {
      role: Role.NURSE,
      email: envValue('SEED_NURSE_EMAIL') ?? 'nurse@istoriamed.tl',
      username: envValue('SEED_NURSE_USERNAME') ?? 'nurse',
      fullName: envValue('SEED_NURSE_NAME') ?? 'Inês Soares',
      medicalLicenseNo:
        envValue('SEED_NURSE_LICENSE') ?? 'NUR-2024-001',
    },
    {
      role: Role.MIDWIFE,
      email: envValue('SEED_MIDWIFE_EMAIL') ?? 'midwife@istoriamed.tl',
      username: envValue('SEED_MIDWIFE_USERNAME') ?? 'midwife',
      fullName: envValue('SEED_MIDWIFE_NAME') ?? 'Ana Paula Pinto',
      medicalLicenseNo:
        envValue('SEED_MIDWIFE_LICENSE') ?? 'MID-2024-001',
    },
  ];

  for (const member of staff) {
    await upsertUser({
      email: member.email,
      username: member.username,
      passwordHash,
      fullName: member.fullName,
      role: member.role,
      facilityId: facility.id,
      medicalLicenseNo: member.medicalLicenseNo,
    });
  }
}

async function main() {
  await seedSuperAdmin();
  await seedStaff();
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });

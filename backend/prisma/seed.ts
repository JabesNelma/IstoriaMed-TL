import 'dotenv/config';
import { PrismaClient, Role } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

function requiredEnv(name: string): string {
  const value = process.env[name]?.trim();
  if (!value) {
    throw new Error(
      `Missing required env ${name}. Configure it before running the seed (see backend/.env.example).`,
    );
  }
  return value;
}

async function seedSuperAdmin() {
  const email = requiredEnv('SUPER_ADMIN_EMAIL').toLowerCase();
  const username = requiredEnv('SUPER_ADMIN_USERNAME').toLowerCase();
  const password = requiredEnv('SUPER_ADMIN_PASSWORD');
  const fullName = process.env.SUPER_ADMIN_NAME?.trim() || 'Super Admin';

  const passwordHash = await bcrypt.hash(password, 12);
  const existing = await prisma.user.findFirst({
    where: { OR: [{ email }, { username }] },
  });
  if (existing) {
    await prisma.user.update({
      where: { id: existing.id },
      data: {
        email,
        username,
        fullName,
        passwordHash,
        role: Role.SUPER_ADMIN,
        isActive: true,
        deletedAt: null,
        syncVersion: { increment: 1 },
      },
    });
    console.log(`Super admin updated: ${email}`);
    return existing.id;
  }
  const created = await prisma.user.create({
    data: {
      email,
      username,
      passwordHash,
      fullName,
      role: Role.SUPER_ADMIN,
    },
  });
  console.log(`Super admin created: ${email}`);
  return created.id;
}

async function seedDevStaff() {
  if (process.env.SEED_DEV_STAFF !== 'true') {
    console.log('SEED_DEV_STAFF is not true; skipping development staff seed.');
    return;
  }
  const password = requiredEnv('SEED_DEV_STAFF_PASSWORD');
  const facilityName =
    process.env.SEED_DEV_FACILITY_NAME?.trim() || 'HNGV Dili (Demo)';
  const facilityCode = (
    process.env.SEED_DEV_FACILITY_CODE?.trim() || 'HNGV-DEMO'
  ).toUpperCase();

  let facility = await prisma.facility.findUnique({
    where: { code: facilityCode },
  });
  if (!facility) {
    facility = await prisma.facility.create({
      data: {
        name: facilityName,
        code: facilityCode,
        municipality: 'Dili',
      },
    });
    console.log(`Demo facility created: ${facilityCode}`);
  }

  const staff = [
    {
      email: 'admin.rs@istoriamed.local',
      username: 'devadminrs',
      fullName: 'Admin Rumah Sakit Demo',
      role: Role.HOSPITAL_ADMIN,
    },
    {
      email: 'doctor@istoriamed.local',
      username: 'devdoctor',
      fullName: 'Dr. Demo Doctor',
      role: Role.DOCTOR,
      medicalLicenseNo: 'DEMO-LIC-DOC-001',
    },
    {
      email: 'nurse@istoriamed.local',
      username: 'devnurse',
      fullName: 'Nurse Demo',
      role: Role.NURSE,
      medicalLicenseNo: 'DEMO-LIC-NUR-001',
    },
    {
      email: 'midwife@istoriamed.local',
      username: 'devmidwife',
      fullName: 'Midwife Demo',
      role: Role.MIDWIFE,
      medicalLicenseNo: 'DEMO-LIC-MID-001',
    },
  ];

  const passwordHash = await bcrypt.hash(password, 12);
  for (const member of staff) {
    const existing = await prisma.user.findUnique({
      where: { email: member.email },
    });
    if (existing) {
      await prisma.user.update({
        where: { id: existing.id },
        data: {
          fullName: member.fullName,
          role: member.role,
          facilityId: facility.id,
          medicalLicenseNo: member.medicalLicenseNo ?? null,
          passwordHash,
          isActive: true,
          deletedAt: null,
          syncVersion: { increment: 1 },
        },
      });
      console.log(`Dev staff updated: ${member.email} (${member.role})`);
      continue;
    }
    await prisma.user.create({
      data: {
        email: member.email,
        username: member.username,
        passwordHash,
        fullName: member.fullName,
        role: member.role,
        facilityId: facility.id,
        medicalLicenseNo: member.medicalLicenseNo ?? null,
      },
    });
    console.log(`Dev staff created: ${member.email} (${member.role})`);
  }
}

async function main() {
  await seedSuperAdmin();
  await seedDevStaff();
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });

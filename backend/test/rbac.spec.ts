import { INestApplication } from '@nestjs/common';
import { PrismaClient, Role } from '@prisma/client';
import request from 'supertest';
import {
  auth,
  createFacility,
  createPatientForUser,
  createTestApp,
  createUser,
  createUserWithLogin,
  login,
  resetDatabase,
  TEST_PASSWORD,
} from './helpers';

describe('RBAC, facilities, users & admin-only patient registration', () => {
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

  async function seedFacilitiesAndAdmins() {
    const facilityA = await createFacility(prisma, 'Hospital A', 'HOSP-A');
    const facilityB = await createFacility(prisma, 'Hospital B', 'HOSP-B');
    const superAdmin = await createUserWithLogin(app, prisma, {
      email: 'super@example.com',
      username: 'superadmin',
      role: Role.SUPER_ADMIN,
    });
    const adminA = await createUserWithLogin(app, prisma, {
      email: 'admina@example.com',
      username: 'admina',
      role: Role.HOSPITAL_ADMIN,
      facilityId: facilityA.id,
    });
    const adminB = await createUserWithLogin(app, prisma, {
      email: 'adminb@example.com',
      username: 'adminb',
      role: Role.HOSPITAL_ADMIN,
      facilityId: facilityB.id,
    });
    const doctorA = await createUserWithLogin(app, prisma, {
      email: 'doctora@example.com',
      username: 'doctora',
      role: Role.DOCTOR,
      facilityId: facilityA.id,
    });
    const nurseA = await createUserWithLogin(app, prisma, {
      email: 'nursea@example.com',
      username: 'nursea',
      role: Role.NURSE,
      facilityId: facilityA.id,
    });
    return { facilityA, facilityB, superAdmin, adminA, adminB, doctorA, nurseA };
  }

  it('only HOSPITAL_ADMIN/SUPER_ADMIN can create patients', async () => {
    const { facilityA, facilityB, superAdmin, adminA, doctorA, nurseA } =
      await seedFacilitiesAndAdmins();
    const patientUser = await createUserWithLogin(app, prisma, {
      email: 'patient@example.com',
      username: 'patient1',
      role: Role.PATIENT,
      facilityId: facilityA.id,
    });

    const created = await request(app.getHttpServer())
      .post('/patients')
      .set(auth(adminA.accessToken))
      .send({
        fullName: 'Admin Created Patient',
        birthDate: '2000-01-02',
        phone: '70000001',
        facilityId: facilityB.id,
      })
      .expect(403);
    expect(created.body.message).toBeDefined();

    const ok = await request(app.getHttpServer())
      .post('/patients')
      .set(auth(adminA.accessToken))
      .send({
        fullName: 'Admin Created Patient',
        birthDate: '2000-01-02',
        facilityId: facilityA.id,
      })
      .expect(201);
    expect(ok.body.facilityId).toBe(facilityA.id);
    expect(ok.body.birthYear).toBe(2000);

    await request(app.getHttpServer())
      .post('/patients')
      .set(auth(doctorA.accessToken))
      .send({ fullName: 'Doctor Patient', facilityId: facilityA.id })
      .expect(403);
    await request(app.getHttpServer())
      .post('/patients')
      .set(auth(nurseA.accessToken))
      .send({ fullName: 'Nurse Patient', facilityId: facilityA.id })
      .expect(403);
    await request(app.getHttpServer())
      .post('/patients')
      .set(auth(patientUser.accessToken))
      .send({ fullName: 'Self Patient', facilityId: facilityA.id })
      .expect(403);

    // SUPER_ADMIN must specify a facility
    await request(app.getHttpServer())
      .post('/patients')
      .set(auth(superAdmin.accessToken))
      .send({ fullName: 'No Facility' })
      .expect(400);
    const superCreated = await request(app.getHttpServer())
      .post('/patients')
      .set(auth(superAdmin.accessToken))
      .send({ fullName: 'Super Created', facilityId: facilityB.id })
      .expect(201);
    expect(superCreated.body.facilityId).toBe(facilityB.id);
  });

  it('patient stats and list are facility scoped', async () => {
    const { facilityA, facilityB, adminA, adminB } =
      await seedFacilitiesAndAdmins();
    await prisma.patient.createMany({
      data: [
        { facilityId: facilityA.id, fullName: 'A1' },
        { facilityId: facilityA.id, fullName: 'A2' },
        { facilityId: facilityB.id, fullName: 'B1' },
      ],
    });

    const statsA = await request(app.getHttpServer())
      .get('/patients/stats')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(statsA.body.totalPatients).toBe(2);

    const statsB = await request(app.getHttpServer())
      .get('/patients/stats')
      .set(auth(adminB.accessToken))
      .expect(200);
    expect(statsB.body.totalPatients).toBe(1);

    await request(app.getHttpServer())
      .get(`/patients/stats?facilityId=${facilityB.id}`)
      .set(auth(adminA.accessToken))
      .expect(403);

    const listA = await request(app.getHttpServer())
      .get('/patients?search=a')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(listA.body).toHaveLength(2);
    expect(listA.body.every((p: { facilityId: string }) => p.facilityId === facilityA.id)).toBe(true);

    const patientB = await prisma.patient.findFirst({
      where: { facilityId: facilityB.id },
    });
    await request(app.getHttpServer())
      .get(`/patients/${patientB!.id}`)
      .set(auth(adminA.accessToken))
      .expect(403);
  });

  it('patients can only read their own profile/records and cannot list all patients', async () => {
    const facility = await createFacility(prisma, 'Hospital A', 'HOSP-A');
    const patientA = await createUserWithLogin(app, prisma, {
      email: 'pa@example.com',
      username: 'patienta',
      role: Role.PATIENT,
    });
    const patientB = await createUserWithLogin(app, prisma, {
      email: 'pb@example.com',
      username: 'patientb',
      role: Role.PATIENT,
    });
    const profileA = await createPatientForUser(
      prisma,
      patientA.user.id,
      facility.id,
      'Patient A',
    );
    const profileB = await createPatientForUser(
      prisma,
      patientB.user.id,
      facility.id,
      'Patient B',
    );
    await request(app.getHttpServer())
      .get('/patients')
      .set(auth(patientA.accessToken))
      .expect(403);
    await request(app.getHttpServer())
      .get(`/patients/${profileB.id}`)
      .set(auth(patientA.accessToken))
      .expect(403);
    const own = await request(app.getHttpServer())
      .get(`/patients/${profileA.id}`)
      .set(auth(patientA.accessToken))
      .expect(200);
    expect(own.body.id).toBe(profileA.id);
  });

  it('SUPER_ADMIN manages facilities, staff accounts and role assignment', async () => {
    const { facilityA, adminA, doctorA } = await seedFacilitiesAndAdmins();
    const superLogin = await login(app, 'superadmin');
    const header = auth(superLogin.accessToken);

    await request(app.getHttpServer())
      .post('/facilities')
      .set(auth(adminA.accessToken))
      .send({ name: 'New', code: 'NEW' })
      .expect(403);

    const facility = await request(app.getHttpServer())
      .post('/facilities')
      .set(header)
      .send({ name: 'Clinic C', code: 'clinic-c' })
      .expect(201);
    expect(facility.body.code).toBe('CLINIC-C');

    await request(app.getHttpServer())
      .get('/users')
      .set(auth(doctorA.accessToken))
      .expect(403);

    const created = await request(app.getHttpServer())
      .post('/users')
      .set(header)
      .send({
        email: 'newadmin@example.com',
        username: 'newadmin',
        password: 'StrongPass123',
        fullName: 'New Hospital Admin',
        role: 'HOSPITAL_ADMIN',
        facilityId: facilityA.id,
      })
      .expect(201);
    expect(created.body.role).toBe('HOSPITAL_ADMIN');
    expect(created.body.passwordHash).toBeUndefined();

    await request(app.getHttpServer())
      .post('/users')
      .set(header)
      .send({
        email: 'notpatient@example.com',
        username: 'notpatient',
        password: 'StrongPass123',
        fullName: 'Patient via Users',
        role: 'PATIENT',
      })
      .expect(403);

    const updated = await request(app.getHttpServer())
      .patch(`/users/${created.body.id}`)
      .set(header)
      .send({ role: 'DOCTOR', facilityId: facility.body.id })
      .expect(200);
    expect(updated.body.role).toBe('DOCTOR');
    expect(updated.body.facilityId).toBe(facility.body.id);

    const listed = await request(app.getHttpServer())
      .get('/users?role=DOCTOR')
      .set(header)
      .expect(200);
    expect(listed.body.some((u: { id: string }) => u.id === created.body.id)).toBe(true);

    const doctorsForAdminA = await request(app.getHttpServer())
      .get('/users/doctors')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(
      doctorsForAdminA.body.every(
        (d: { facilityId: string }) => d.facilityId === facilityA.id,
      ),
    ).toBe(true);
    expect(
      doctorsForAdminA.body.some((d: { id: string }) => d.id === created.body.id),
    ).toBe(false);

    // New staff can log in with the provided password
    await request(app.getHttpServer())
      .post('/auth/login')
      .send({ identifier: 'newadmin', password: 'StrongPass123' })
      .expect(200);
  });

  it('non-admin roles cannot modify users or facilities', async () => {
    const { facilityA, adminA, doctorA } = await seedFacilitiesAndAdmins();
    const superLogin = await login(app, 'superadmin');
    const someUser = await createUser(prisma, {
      email: 'target@example.com',
      username: 'targetuser',
      role: Role.NURSE,
      facilityId: facilityA.id,
    });
    await request(app.getHttpServer())
      .post('/users')
      .set(auth(adminA.accessToken))
      .send({
        email: 'x@example.com',
        username: 'xuser',
        password: 'StrongPass123',
        fullName: 'X',
        role: 'DOCTOR',
        facilityId: facilityA.id,
      })
      .expect(403);
    await request(app.getHttpServer())
      .patch(`/users/${someUser.id}`)
      .set(auth(doctorA.accessToken))
      .send({ role: 'SUPER_ADMIN' })
      .expect(403);
    await request(app.getHttpServer())
      .patch(`/facilities/${facilityA.id}`)
      .set(auth(superLogin.accessToken))
      .send({ name: 'Hospital A Updated' })
      .expect(200);
  });

  it('password is hashed and never returned', async () => {
    await createUser(prisma, {
      email: 'hash@example.com',
      username: 'hashuser',
      role: Role.DOCTOR,
      password: TEST_PASSWORD,
    });
    const user = await prisma.user.findUnique({
      where: { email: 'hash@example.com' },
    });
    expect(user?.passwordHash).toBeTruthy();
    expect(user?.passwordHash).not.toBe(TEST_PASSWORD);
    const res = await request(app.getHttpServer())
      .post('/auth/login')
      .send({ identifier: 'hash@example.com', password: TEST_PASSWORD })
      .expect(200);
    expect(res.body.user.passwordHash).toBeUndefined();
  });
});

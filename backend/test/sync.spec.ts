import { INestApplication } from '@nestjs/common';
import { PrismaClient, Role } from '@prisma/client';
import request from 'supertest';
import {
  auth,
  createFacility,
  createPatientForUser,
  createTestApp,
  createUserWithLogin,
  resetDatabase,
} from './helpers';

describe('Offline sync foundation (pull/push batch, idempotent, scoped)', () => {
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

  async function seed() {
    const facilityA = await createFacility(prisma, 'Hospital A', 'HOSP-A');
    const facilityB = await createFacility(prisma, 'Hospital B', 'HOSP-B');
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
      fullName: 'Dr. Sync',
      role: Role.DOCTOR,
      facilityId: facilityA.id,
    });
    const nurseA = await createUserWithLogin(app, prisma, {
      email: 'nursea@example.com',
      username: 'nursea',
      role: Role.NURSE,
      facilityId: facilityA.id,
    });
    const patientAUser = await createUserWithLogin(app, prisma, {
      email: 'pa@example.com',
      username: 'patienta',
      role: Role.PATIENT,
    });
    const patientBUser = await createUserWithLogin(app, prisma, {
      email: 'pb@example.com',
      username: 'patientb',
      role: Role.PATIENT,
    });
    const patientA = await createPatientForUser(
      prisma,
      patientAUser.user.id,
      facilityA.id,
      'Sync Patient A',
    );
    const patientB = await createPatientForUser(
      prisma,
      patientBUser.user.id,
      facilityA.id,
      'Sync Patient B',
    );
    const patientOtherFacility = await createPatientForUser(
      prisma,
      (
        await createUserWithLogin(app, prisma, {
          email: 'pc@example.com',
          username: 'patientc',
          role: Role.PATIENT,
        })
      ).user.id,
      facilityB.id,
      'Other Facility Patient',
    );
    return {
      facilityA,
      facilityB,
      adminA,
      adminB,
      doctorA,
      nurseA,
      patientAUser,
      patientBUser,
      patientA,
      patientB,
      patientOtherFacility,
    };
  }

  it('push is idempotent by clientId and supports updates via newer updatedAt', async () => {
    const { adminA, adminB } = await seed();
    const change = {
      resource: 'medicine_stocks',
      clientId: 'stock-client-1',
      operation: 'upsert',
      data: {
        medicineName: 'Paracetamol',
        quantity: 10,
        unit: 'tablet',
        minimumQuantity: 2,
      },
    };

    const first = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({ changes: [change] })
      .expect(200);
    expect(first.body.results[0].status).toBe('created');
    const serverId = first.body.results[0].serverId;
    expect(serverId).toBeTruthy();

    const retry = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({ changes: [change] })
      .expect(200);
    expect(retry.body.results[0].status).toBe('skipped');

    const future = new Date(Date.now() + 60_000).toISOString();
    const updated = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({
        changes: [
          {
            ...change,
            updatedAt: future,
            data: { ...change.data, quantity: 25 },
          },
        ],
      })
      .expect(200);
    expect(updated.body.results[0].status).toBe('updated');
    expect(updated.body.results[0].serverId).toBe(serverId);

    const stocks = await request(app.getHttpServer())
      .get('/medicine-stocks')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(stocks.body[0].quantity).toBe(25);

    // Other facility cannot update the same clientId
    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminB.accessToken))
      .send({
        changes: [
          {
            ...change,
            updatedAt: new Date(Date.now() + 120_000).toISOString(),
            data: { ...change.data, quantity: 999 },
          },
        ],
      })
      .expect(403);

    const pull = await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(adminA.accessToken))
      .send({ resource: 'medicine_stocks' })
      .expect(200);
    expect(pull.body.changes.medicine_stocks).toHaveLength(1);
    expect(pull.body.changes.medicine_stocks[0].clientId).toBe('stock-client-1');
    expect(pull.body.changes.medicine_stocks[0].quantity).toBe(25);
  });

  it('admin can push/pull patients scoped to their facility', async () => {
    const { adminA, adminB } = await seed();
    const res = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({
        changes: [
          {
            resource: 'patients',
            clientId: 'patient-sync-1',
            operation: 'upsert',
            data: {
              fullName: 'Offline Patient',
              birthDate: '1999-01-01',
              gender: 'female',
            },
          },
        ],
      })
      .expect(200);
    expect(res.body.results[0].status).toBe('created');

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({
        changes: [
          {
            resource: 'patients',
            clientId: 'patient-sync-2',
            data: { fullName: 'Wrong Facility', facilityId: 'ignored' },
          },
        ],
      })
      .expect(403);

    const pullA = await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(adminA.accessToken))
      .send({ resource: 'patients' })
      .expect(200);
    expect(
      pullA.body.changes.patients.some(
        (p: { clientId: string }) => p.clientId === 'patient-sync-1',
      ),
    ).toBe(true);

    const pullB = await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(adminB.accessToken))
      .send({ resource: 'patients' })
      .expect(200);
    expect(
      pullB.body.changes.patients.some(
        (p: { clientId: string }) => p.clientId === 'patient-sync-1',
      ),
    ).toBe(false);
  });

  it('medical records sync is append-only and rejects cross-role/cross-facility use', async () => {
    const {
      doctorA,
      nurseA,
      adminA,
      patientA,
      patientOtherFacility,
    } = await seed();
    const createChange = {
      resource: 'medical_records',
      clientId: 'mr-sync-1',
      operation: 'upsert',
      data: {
        patientId: patientA.id,
        subjective: 'Sync SOAP',
        assessmentDiagnosis: 'ISPA',
      },
    };

    const created = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(doctorA.accessToken))
      .send({ changes: [createChange] })
      .expect(200);
    expect(created.body.results[0].status).toBe('created');

    const retry = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(doctorA.accessToken))
      .send({ changes: [createChange] })
      .expect(200);
    expect(retry.body.results[0].status).toBe('skipped');

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(doctorA.accessToken))
      .send({
        changes: [
          {
            ...createChange,
            updatedAt: new Date(Date.now() + 60_000).toISOString(),
            data: { ...createChange.data, subjective: 'Edited' },
          },
        ],
      })
      .expect(403);

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(doctorA.accessToken))
      .send({
        changes: [
          {
            resource: 'medical_records',
            clientId: 'mr-sync-1',
            operation: 'delete',
          },
        ],
      })
      .expect(403);

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(doctorA.accessToken))
      .send({
        changes: [
          {
            resource: 'medical_records',
            clientId: 'mr-sync-2',
            data: {
              patientId: patientOtherFacility.id,
              subjective: 'Cross facility',
            },
          },
        ],
      })
      .expect(403);

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(nurseA.accessToken))
      .send({
        changes: [
          {
            resource: 'medical_records',
            clientId: 'mr-sync-3',
            data: {
              patientId: patientA.id,
              subjective: 'Nurse SOAP',
              assessmentDiagnosis: 'Should fail',
            },
          },
        ],
      })
      .expect(403);

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({
        changes: [
          {
            resource: 'medical_records',
            clientId: 'mr-sync-4',
            data: { patientId: patientA.id, subjective: 'Admin cannot write' },
          },
        ],
      })
      .expect(403);

    const pulled = await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(doctorA.accessToken))
      .send({ resource: 'medical_records' })
      .expect(200);
    expect(
      pulled.body.changes.medical_records.some(
        (r: { clientId: string }) => r.clientId === 'mr-sync-1',
      ),
    ).toBe(true);
  });

  it('patient sync is limited to own resources', async () => {
    const { patientAUser, patientBUser, patientA } = await seed();
    const created = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(patientAUser.accessToken))
      .send({
        changes: [
          {
            resource: 'notifications',
            clientId: 'notif-1',
            data: {
              scheduledTime: new Date().toISOString(),
              type: 'MEDICATION',
              title: 'Obat',
              body: 'Minum obat',
            },
          },
        ],
      })
      .expect(200);
    expect(created.body.results[0].status).toBe('created');

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(patientBUser.accessToken))
      .send({
        changes: [
          {
            resource: 'notifications',
            clientId: 'notif-1',
            updatedAt: new Date(Date.now() + 60_000).toISOString(),
            data: { isCompleted: true },
          },
        ],
      })
      .expect(403);

    await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(patientAUser.accessToken))
      .send({ resource: 'medicine_stocks' })
      .expect(403);

    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(patientAUser.accessToken))
      .send({
        changes: [
          {
            resource: 'patients',
            clientId: 'not-allowed',
            data: { fullName: 'Nope' },
          },
        ],
      })
      .expect(403);

    const pulled = await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(patientAUser.accessToken))
      .send({ resource: 'notifications' })
      .expect(200);
    expect(pulled.body.changes.notifications).toHaveLength(1);
    expect(pulled.body.changes.notifications[0].patientId).toBe(patientA.id);

    const patientsPull = await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(patientAUser.accessToken))
      .send({ resource: 'patients' })
      .expect(200);
    expect(patientsPull.body.changes.patients).toHaveLength(1);
    expect(patientsPull.body.changes.patients[0].id).toBe(patientA.id);
  });

  it('users pull exposes facility staff without secrets and serverId fallback updates server-created row', async () => {
    const { adminA, doctorA, patientAUser, facilityA } = await seed();

    const usersPull = await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(adminA.accessToken))
      .send({ resource: 'users' })
      .expect(200);
    const users = usersPull.body.changes.users as Array<Record<string, unknown>>;
    expect(users.some((u) => u.id === doctorA.user.id)).toBe(true);
    expect(users.some((u) => u.facilityId === facilityA.id)).toBe(true);
    for (const user of users) {
      expect(user).not.toHaveProperty('passwordHash');
    }

    await request(app.getHttpServer())
      .post('/sync/pull')
      .set(auth(patientAUser.accessToken))
      .send({ resource: 'users' })
      .expect(403);

    // Pasien dibuat via REST (clientId null), lalu diubah dari klien yang
    // menyimpan server id sebagai fallback -> tidak membuat duplikat.
    const created = await request(app.getHttpServer())
      .post('/patients')
      .set(auth(adminA.accessToken))
      .send({ fullName: 'Server Created Patient', birthDate: '1990-01-01' })
      .expect(201);
    const updated = await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({
        changes: [
          {
            resource: 'patients',
            clientId: created.body.id,
            serverId: created.body.id,
            operation: 'upsert',
            updatedAt: new Date(Date.now() + 60_000).toISOString(),
            data: { fullName: 'Updated Via Server Id', phone: '70001111' },
          },
        ],
      })
      .expect(200);
    expect(updated.body.results[0].status).toBe('updated');
    expect(updated.body.results[0].serverId).toBe(created.body.id);
    const count = await prisma.patient.count({
      where: { fullName: 'Updated Via Server Id' },
    });
    expect(count).toBe(1);
  });

  it('batch push is atomic and rolls back on a rejected change', async () => {
    const { adminA, patientA } = await seed();
    await request(app.getHttpServer())
      .post('/sync/push')
      .set(auth(adminA.accessToken))
      .send({
        changes: [
          {
            resource: 'medicine_stocks',
            clientId: 'rollback-stock',
            data: { medicineName: 'Rollback', quantity: 1, unit: 'box' },
          },
          {
            resource: 'medical_records',
            clientId: 'not-allowed-record',
            data: { patientId: patientA.id, subjective: 'Admin cannot create' },
          },
        ],
      })
      .expect(403);

    const stock = await prisma.medicineStock.findUnique({
      where: { clientId: 'rollback-stock' },
    });
    expect(stock).toBeNull();
  });
});

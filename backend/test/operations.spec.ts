import { INestApplication } from '@nestjs/common';
import { PrismaClient, Role } from '@prisma/client';
import request from 'supertest';
import {
  auth,
  createFacility,
  createTestApp,
  createUserWithLogin,
  resetDatabase,
} from './helpers';

describe('Medicine stocks & doctor schedules (admin operations)', () => {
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
      fullName: 'Dr. A',
      role: Role.DOCTOR,
      facilityId: facilityA.id,
    });
    const doctorB = await createUserWithLogin(app, prisma, {
      email: 'doctorb@example.com',
      username: 'doctorb',
      role: Role.DOCTOR,
      facilityId: facilityB.id,
    });
    const nurseA = await createUserWithLogin(app, prisma, {
      email: 'nursea@example.com',
      username: 'nursea',
      role: Role.NURSE,
      facilityId: facilityA.id,
    });
    const patientA = await createUserWithLogin(app, prisma, {
      email: 'pa@example.com',
      username: 'patienta',
      role: Role.PATIENT,
    });
    return {
      facilityA,
      facilityB,
      superAdmin,
      adminA,
      adminB,
      doctorA,
      doctorB,
      nurseA,
      patientA,
    };
  }

  function datePlus(days: number) {
    return new Date(Date.now() + days * 86_400_000).toISOString().slice(0, 10);
  }

  it('medicine stocks CRUD + adjust with facility scoping', async () => {
    const { facilityB, adminA, adminB, doctorA, patientA, superAdmin } =
      await seed();
    const created = await request(app.getHttpServer())
      .post('/medicine-stocks')
      .set(auth(adminA.accessToken))
      .send({
        medicineName: 'Paracetamol 500mg',
        quantity: 10,
        unit: 'tablet',
        minimumQuantity: 5,
      })
      .expect(201);
    expect(created.body.facilityId).not.toBe(facilityB.id);
    const id = created.body.id;

    const added = await request(app.getHttpServer())
      .post(`/medicine-stocks/${id}/adjust`)
      .set(auth(adminA.accessToken))
      .send({ delta: 5 })
      .expect(201);
    expect(added.body.quantity).toBe(15);

    await request(app.getHttpServer())
      .post(`/medicine-stocks/${id}/adjust`)
      .set(auth(adminA.accessToken))
      .send({ delta: -20 })
      .expect(400);
    const subtracted = await request(app.getHttpServer())
      .post(`/medicine-stocks/${id}/adjust`)
      .set(auth(adminA.accessToken))
      .send({ delta: -3 })
      .expect(201);
    expect(subtracted.body.quantity).toBe(12);

    const updated = await request(app.getHttpServer())
      .patch(`/medicine-stocks/${id}`)
      .set(auth(adminA.accessToken))
      .send({ minimumQuantity: 15 })
      .expect(200);
    expect(updated.body.minimumQuantity).toBe(15);

    const listA = await request(app.getHttpServer())
      .get('/medicine-stocks')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(listA.body).toHaveLength(1);
    const listB = await request(app.getHttpServer())
      .get('/medicine-stocks')
      .set(auth(adminB.accessToken))
      .expect(200);
    expect(listB.body).toHaveLength(0);

    await request(app.getHttpServer())
      .patch(`/medicine-stocks/${id}`)
      .set(auth(adminB.accessToken))
      .send({ quantity: 0 })
      .expect(403);
    await request(app.getHttpServer())
      .post(`/medicine-stocks/${id}/adjust`)
      .set(auth(adminB.accessToken))
      .send({ delta: 1 })
      .expect(403);
    await request(app.getHttpServer())
      .delete(`/medicine-stocks/${id}`)
      .set(auth(adminB.accessToken))
      .expect(403);

    await request(app.getHttpServer())
      .get('/medicine-stocks')
      .set(auth(doctorA.accessToken))
      .expect(403);
    await request(app.getHttpServer())
      .post('/medicine-stocks')
      .set(auth(doctorA.accessToken))
      .send({ medicineName: 'X', quantity: 1, unit: 'x' })
      .expect(403);
    await request(app.getHttpServer())
      .get('/medicine-stocks')
      .set(auth(patientA.accessToken))
      .expect(403);

    await request(app.getHttpServer())
      .post('/medicine-stocks')
      .set(auth(superAdmin.accessToken))
      .send({ medicineName: 'X', quantity: 1, unit: 'x' })
      .expect(400);
    await request(app.getHttpServer())
      .post('/medicine-stocks')
      .set(auth(superAdmin.accessToken))
      .send({
        medicineName: 'X',
        quantity: 1,
        unit: 'x',
        facilityId: facilityB.id,
      })
      .expect(201);

    await request(app.getHttpServer())
      .delete(`/medicine-stocks/${id}`)
      .set(auth(adminA.accessToken))
      .expect(200);
    const listAfter = await request(app.getHttpServer())
      .get('/medicine-stocks')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(listAfter.body).toHaveLength(0);
  });

  it('doctor schedules CRUD, overlap detection, filters and presence', async () => {
    const { adminA, adminB, doctorA, doctorB, nurseA, patientA } = await seed();
    const date = datePlus(1);
    const created = await request(app.getHttpServer())
      .post('/doctor-schedules')
      .set(auth(adminA.accessToken))
      .send({
        doctorId: doctorA.user.id,
        scheduleDate: date,
        startTime: '08:00',
        endTime: '12:00',
      })
      .expect(201);
    const id = created.body.id;
    expect(created.body.isPresent).toBe(false);

    await request(app.getHttpServer())
      .post('/doctor-schedules')
      .set(auth(adminA.accessToken))
      .send({
        doctorId: doctorA.user.id,
        scheduleDate: date,
        startTime: '11:00',
        endTime: '13:00',
      })
      .expect(409);

    await request(app.getHttpServer())
      .post('/doctor-schedules')
      .set(auth(adminA.accessToken))
      .send({
        doctorId: doctorB.user.id,
        scheduleDate: date,
        startTime: '13:00',
        endTime: '14:00',
      })
      .expect(400);

    await request(app.getHttpServer())
      .post('/doctor-schedules')
      .set(auth(adminA.accessToken))
      .send({
        doctorId: doctorA.user.id,
        scheduleDate: date,
        startTime: '14:00',
        endTime: '13:00',
      })
      .expect(400);

    const present = await request(app.getHttpServer())
      .patch(`/doctor-schedules/${id}`)
      .set(auth(adminA.accessToken))
      .send({ isPresent: true })
      .expect(200);
    expect(present.body.isPresent).toBe(true);

    const byDate = await request(app.getHttpServer())
      .get(`/doctor-schedules?date=${date}&fromTime=09:00&toTime=10:00`)
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(byDate.body).toHaveLength(1);
    expect(byDate.body[0].doctor.id).toBe(doctorA.user.id);

    const outsideHours = await request(app.getHttpServer())
      .get(`/doctor-schedules?date=${date}&fromTime=12:00&toTime=13:00`)
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(outsideHours.body).toHaveLength(0);

    const presentOnly = await request(app.getHttpServer())
      .get(`/doctor-schedules?date=${date}&isPresent=true`)
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(presentOnly.body).toHaveLength(1);

    const absentOnly = await request(app.getHttpServer())
      .get(`/doctor-schedules?date=${date}&isPresent=false`)
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(absentOnly.body).toHaveLength(0);

    const listB = await request(app.getHttpServer())
      .get('/doctor-schedules')
      .set(auth(adminB.accessToken))
      .expect(200);
    expect(listB.body).toHaveLength(0);

    await request(app.getHttpServer())
      .patch(`/doctor-schedules/${id}`)
      .set(auth(adminB.accessToken))
      .send({ isPresent: false })
      .expect(403);

    const nurseList = await request(app.getHttpServer())
      .get(`/doctor-schedules?date=${date}`)
      .set(auth(nurseA.accessToken))
      .expect(200);
    expect(nurseList.body).toHaveLength(1);

    await request(app.getHttpServer())
      .post('/doctor-schedules')
      .set(auth(nurseA.accessToken))
      .send({
        doctorId: doctorA.user.id,
        scheduleDate: date,
        startTime: '15:00',
        endTime: '16:00',
      })
      .expect(403);

    await request(app.getHttpServer())
      .get('/doctor-schedules')
      .set(auth(patientA.accessToken))
      .expect(403);

    await request(app.getHttpServer())
      .delete(`/doctor-schedules/${id}`)
      .set(auth(adminA.accessToken))
      .expect(200);
  });
});

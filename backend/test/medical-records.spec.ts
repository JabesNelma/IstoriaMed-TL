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

describe('Medical records, prescriptions, notifications & today consultations', () => {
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
      fullName: 'Dr. Ana',
      role: Role.DOCTOR,
      facilityId: facilityA.id,
    });
    const nurseA = await createUserWithLogin(app, prisma, {
      email: 'nursea@example.com',
      username: 'nursea',
      fullName: 'Nurse Ana',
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
      'Patient A',
    );
    const patientB = await createPatientForUser(
      prisma,
      patientBUser.user.id,
      facilityA.id,
      'Patient B',
    );
    const otherFacilityPatient = await createPatientForUser(
      prisma,
      (
        await createUserWithLogin(app, prisma, {
          email: 'pc@example.com',
          username: 'patientc',
          role: Role.PATIENT,
        })
      ).user.id,
      facilityB.id,
      'Patient C',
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
      otherFacilityPatient,
    };
  }

  function tomorrowDate() {
    const d = new Date(Date.now() + 2 * 86_400_000);
    return d.toISOString().slice(0, 10);
  }

  it('doctor creates append-only medical record with audit metadata, prescriptions and reminders', async () => {
    const { doctorA, patientAUser, patientA } = await seed();
    const startDate = new Date().toISOString().slice(0, 10);
    const res = await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({
        patientId: patientA.id,
        subjective: 'Demam tiga hari',
        bloodPressureSystolic: 120,
        bloodPressureDiastolic: 80,
        temperature: 38.2,
        weight: 55.5,
        pulse: 88,
        assessmentDiagnosis: 'ISPA',
        treatmentPlan: 'Istirahat dan obat',
        nextCheckupDate: tomorrowDate(),
        prescriptions: [
          {
            medicineName: 'Paracetamol 500mg',
            dosage: '1 tablet',
            frequencyPerDay: 2,
            durationDays: 3,
            reminderTimes: ['08:00', '20:00'],
            startDate,
          },
        ],
        examinerName: 'Spoofed Name',
      })
      .expect(400);

    const ok = await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({
        patientId: patientA.id,
        subjective: 'Demam tiga hari',
        bloodPressureSystolic: 120,
        bloodPressureDiastolic: 80,
        temperature: 38.2,
        weight: 55.5,
        pulse: 88,
        assessmentDiagnosis: 'ISPA',
        treatmentPlan: 'Istirahat dan obat',
        nextCheckupDate: tomorrowDate(),
        prescriptions: [
          {
            medicineName: 'Paracetamol 500mg',
            dosage: '1 tablet',
            frequencyPerDay: 2,
            durationDays: 3,
            reminderTimes: ['08:00', '20:00'],
            startDate,
          },
        ],
      })
      .expect(201);

    expect(ok.body.examinerId).toBe(doctorA.user.id);
    expect(ok.body.examinerName).toBe('Dr. Ana');
    expect(ok.body.examinerRole).toBe('DOCTOR');
    expect(ok.body.facilityName).toBe('Hospital A');
    expect(ok.body.prescriptions).toHaveLength(1);
    expect(ok.body.prescriptions[0].medicineName).toBe('Paracetamol 500mg');
    expect(ok.body.notifications.length).toBe(1 + 3 * 2);

    const recordId = ok.body.id;
    await request(app.getHttpServer())
      .patch(`/medical-records/${recordId}`)
      .set(auth(doctorA.accessToken))
      .send({ subjective: 'Tampered' })
      .expect(404);
    await request(app.getHttpServer())
      .delete(`/medical-records/${recordId}`)
      .set(auth(doctorA.accessToken))
      .expect(404);

    const list = await request(app.getHttpServer())
      .get('/medical-records')
      .set(auth(patientAUser.accessToken))
      .expect(200);
    expect(list.body).toHaveLength(1);
    expect(list.body[0].id).toBe(recordId);

    const prescriptions = await request(app.getHttpServer())
      .get('/prescriptions')
      .set(auth(patientAUser.accessToken))
      .expect(200);
    expect(prescriptions.body).toHaveLength(1);
  });

  it('nurse can only write S/O (A/P and prescriptions forbidden)', async () => {
    const { nurseA, patientA } = await seed();
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(nurseA.accessToken))
      .send({
        patientId: patientA.id,
        subjective: 'Pusing',
        assessmentDiagnosis: 'Hipertensi',
      })
      .expect(403);
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(nurseA.accessToken))
      .send({
        patientId: patientA.id,
        subjective: 'Pusing',
        prescriptions: [
          {
            medicineName: 'Obat',
            dosage: '1',
            frequencyPerDay: 1,
            durationDays: 1,
          },
        ],
      })
      .expect(403);

    const ok = await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(nurseA.accessToken))
      .send({
        patientId: patientA.id,
        subjective: 'Pusing',
        pulse: 70,
      })
      .expect(201);
    expect(ok.body.examinerRole).toBe('NURSE');
    expect(ok.body.assessmentDiagnosis).toBeNull();
  });

  it('rejects cross-facility records, patients and admin record-writing', async () => {
    const { doctorA, adminA, patientA, otherFacilityPatient, patientBUser } =
      await seed();
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({
        patientId: otherFacilityPatient.id,
        subjective: 'Test',
      })
      .expect(403);
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(adminA.accessToken))
      .send({ patientId: patientA.id, subjective: 'Admin attempt' })
      .expect(403);
    await request(app.getHttpServer())
      .get(`/prescriptions?patientId=${patientA.id}`)
      .set(auth(patientBUser.accessToken))
      .expect(403);

    const created = await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({ patientId: patientA.id, subjective: 'Valid' })
      .expect(201);
    await request(app.getHttpServer())
      .get(`/medical-records/${created.body.id}`)
      .set(auth(patientBUser.accessToken))
      .expect(403);
  });

  it('validates SOAP input and next checkup date', async () => {
    const { doctorA, patientA } = await seed();
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({ patientId: patientA.id })
      .expect(400);
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({ patientId: patientA.id, subjective: 'X', temperature: -1 })
      .expect(400);
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({
        patientId: patientA.id,
        subjective: 'X',
        nextCheckupDate: '2000-01-01',
      })
      .expect(400);
  });

  it('today consultations and notification completion are properly scoped', async () => {
    const {
      doctorA,
      adminA,
      adminB,
      patientA,
      patientAUser,
      patientBUser,
    } = await seed();
    await request(app.getHttpServer())
      .post('/medical-records')
      .set(auth(doctorA.accessToken))
      .send({
        patientId: patientA.id,
        subjective: 'Kontrol hari ini',
        nextCheckupDate: tomorrowDate(),
      })
      .expect(201);

    const todayA = await request(app.getHttpServer())
      .get('/medical-records/today-consultations?tzOffset=0')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(todayA.body.consultations).toHaveLength(1);
    expect(todayA.body.consultations[0].patient.fullName).toBe('Patient A');

    const aliasA = await request(app.getHttpServer())
      .get('/patients/today-consultations?tzOffset=0')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(aliasA.body.consultations).toHaveLength(1);

    const todayB = await request(app.getHttpServer())
      .get('/medical-records/today-consultations?tzOffset=0')
      .set(auth(adminB.accessToken))
      .expect(200);
    expect(todayB.body.consultations).toHaveLength(0);

    const past = await request(app.getHttpServer())
      .get('/medical-records/today-consultations?date=1999-01-01&tzOffset=0')
      .set(auth(adminA.accessToken))
      .expect(200);
    expect(past.body.consultations).toHaveLength(0);

    await request(app.getHttpServer())
      .get('/medical-records/today-consultations')
      .set(auth(patientAUser.accessToken))
      .expect(403);

    const notifications = await request(app.getHttpServer())
      .get('/notifications')
      .set(auth(patientAUser.accessToken))
      .expect(200);
    expect(notifications.body.length).toBeGreaterThanOrEqual(1);
    const notificationId = notifications.body[0].id;

    await request(app.getHttpServer())
      .patch(`/notifications/${notificationId}/complete`)
      .set(auth(patientBUser.accessToken))
      .expect(403);

    const completed = await request(app.getHttpServer())
      .patch(`/notifications/${notificationId}/complete`)
      .set(auth(patientAUser.accessToken))
      .expect(200);
    expect(completed.body.isCompleted).toBe(true);
    expect(completed.body.completedAt).toBeTruthy();
  });
});

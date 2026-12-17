import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { NotificationType, Prisma, Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { AuditService } from '../common/audit.service';
import {
  formatDateOnly,
  localDayRangeUtc,
  localTodayString,
  parseDateOnly,
} from '../common/date.util';
import { PrismaService } from '../prisma/prisma.service';
import { CreateMedicalRecordDto } from './dto/medical-record.dto';

const REMINDER_HORIZON_DAYS = 7;

@Injectable()
export class MedicalRecordsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  private facilityScope(actor: AuthUser, requestedFacilityId?: string) {
    if (actor.role === Role.SUPER_ADMIN) return requestedFacilityId ?? null;
    if (!actor.facilityId) {
      throw new ForbiddenException('Account is not assigned to a facility');
    }
    if (requestedFacilityId && requestedFacilityId !== actor.facilityId) {
      throw new ForbiddenException('Cannot access another facility');
    }
    return actor.facilityId;
  }

  async create(actor: AuthUser, dto: CreateMedicalRecordDto) {
    if (
      actor.role !== Role.DOCTOR &&
      actor.role !== Role.NURSE &&
      actor.role !== Role.MIDWIFE
    ) {
      throw new ForbiddenException('Only medical staff can write medical records');
    }
    if (!actor.facilityId) {
      throw new ForbiddenException('Account is not assigned to a facility');
    }
    const facility = await this.prisma.facility.findFirst({
      where: { id: actor.facilityId, deletedAt: null },
    });
    if (!facility) {
      throw new ForbiddenException('Facility not found');
    }

    const patient = await this.prisma.patient.findFirst({
      where: { id: dto.patientId, deletedAt: null },
    });
    if (!patient) throw new NotFoundException('Patient not found');
    if (patient.facilityId !== actor.facilityId) {
      throw new ForbiddenException('Patient belongs to another facility');
    }

    if (
      actor.role !== Role.DOCTOR &&
      ((dto.assessmentDiagnosis && dto.assessmentDiagnosis.trim() !== '') ||
        (dto.treatmentPlan && dto.treatmentPlan.trim() !== '') ||
        (dto.prescriptions && dto.prescriptions.length > 0))
    ) {
      throw new ForbiddenException(
        'Nurse/midwife cannot write assessment, plan, or prescriptions',
      );
    }

    let nextCheckupDate: Date | null = null;
    if (dto.nextCheckupDate) {
      nextCheckupDate = parseDateOnly(dto.nextCheckupDate);
      const now = new Date();
      const todayUtc = new Date(
        Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()),
      );
      if (nextCheckupDate.getTime() < todayUtc.getTime()) {
        throw new BadRequestException('nextCheckupDate cannot be in the past');
      }
    }

    const prescriptionItems = dto.prescriptions ?? [];
    const parsedPrescriptions = prescriptionItems.map((item) => {
      const startDate = item.startDate
        ? parseDateOnly(item.startDate)
        : (() => {
            const now = new Date();
            return new Date(
              Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()),
            );
          })();
      return { ...item, startDateDate: startDate };
    });

    const recordId = await this.prisma.$transaction(async (tx) => {
      const record = await tx.medicalRecord.create({
        data: {
          clientId: dto.clientId ?? null,
          patientId: patient.id,
          examinerId: actor.id,
          examinerName: actor.fullName,
          examinerRole: actor.role,
          facilityId: facility.id,
          facilityName: facility.name,
          subjective: dto.subjective.trim(),
          bloodPressureSystolic: dto.bloodPressureSystolic ?? null,
          bloodPressureDiastolic: dto.bloodPressureDiastolic ?? null,
          temperature: dto.temperature ?? null,
          weight: dto.weight ?? null,
          pulse: dto.pulse ?? null,
          assessmentDiagnosis: dto.assessmentDiagnosis ?? null,
          treatmentPlan: dto.treatmentPlan ?? null,
          nextCheckupDate,
        },
      });

      const notifications: Prisma.NotificationCreateManyInput[] = [];

      if (nextCheckupDate) {
        notifications.push({
          patientId: patient.id,
          userId: patient.userId,
          medicalRecordId: record.id,
          type: NotificationType.CHECKUP,
          title: 'Kontrol ulang',
          body: `Jadwal kontrol pada ${formatDateOnly(nextCheckupDate)}`,
          scheduledTime: nextCheckupDate,
        });
      }

      for (const item of parsedPrescriptions) {
        const prescription = await tx.prescription.create({
          data: {
            medicalRecordId: record.id,
            patientId: patient.id,
            medicineName: item.medicineName.trim(),
            dosage: item.dosage.trim(),
            frequencyPerDay: item.frequencyPerDay,
            durationDays: item.durationDays,
            reminderTimes: item.reminderTimes ?? Prisma.JsonNull,
            startDate: item.startDateDate,
          },
        });

        const times = item.reminderTimes ?? [];
        if (times.length > 0) {
          const days = Math.min(item.durationDays, REMINDER_HORIZON_DAYS);
          for (let day = 0; day < days; day += 1) {
            for (const time of times) {
              const [hour, minute] = time.split(':').map(Number);
              const scheduled = new Date(
                item.startDateDate.getTime() + day * 86_400_000,
              );
              scheduled.setUTCHours(hour, minute, 0, 0);
              notifications.push({
                patientId: patient.id,
                userId: patient.userId,
                prescriptionId: prescription.id,
                medicalRecordId: record.id,
                type: NotificationType.MEDICATION,
                title: `Pengingat obat: ${item.medicineName.trim()}`,
                body: `${item.dosage.trim()} (${item.frequencyPerDay}x/hari)`,
                scheduledTime: scheduled,
              });
            }
          }
        }
      }

      if (notifications.length > 0) {
        await tx.notification.createMany({ data: notifications });
      }

      return record.id;
    });

    await this.audit.log({
      actorId: actor.id,
      facilityId: facility.id,
      action: 'medical_record.create',
      resource: 'medical_record',
      resourceId: recordId,
    });

    return this.prisma.medicalRecord.findUnique({
      where: { id: recordId },
      include: { prescriptions: true, notifications: true },
    });
  }

  async list(
    actor: AuthUser,
    filters: { patientId?: string; facilityId?: string },
  ) {
    if (actor.role === Role.PATIENT) {
      if (!actor.patientId) {
        throw new ForbiddenException('Patient profile not found');
      }
      if (filters.patientId && filters.patientId !== actor.patientId) {
        throw new ForbiddenException('Cannot access another patient');
      }
      return this.prisma.medicalRecord.findMany({
        where: { patientId: actor.patientId, deletedAt: null },
        include: {
          prescriptions: true,
          notifications: true,
          facility: { select: { id: true, name: true, code: true } },
          examiner: { select: { id: true, fullName: true, role: true } },
        },
        orderBy: { createdAt: 'desc' },
      });
    }

    const facilityId = this.facilityScope(actor, filters.facilityId);
    return this.prisma.medicalRecord.findMany({
      where: {
        deletedAt: null,
        ...(facilityId ? { facilityId } : {}),
        ...(filters.patientId ? { patientId: filters.patientId } : {}),
      },
      include: {
        prescriptions: true,
        notifications: true,
        patient: { select: { id: true, fullName: true, birthDate: true } },
        examiner: { select: { id: true, fullName: true, role: true } },
        facility: { select: { id: true, name: true, code: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: 200,
    });
  }

  async findOne(actor: AuthUser, id: string) {
    const record = await this.prisma.medicalRecord.findFirst({
      where: { id, deletedAt: null },
      include: {
        prescriptions: true,
        notifications: true,
        patient: { select: { id: true, fullName: true, birthDate: true } },
        examiner: { select: { id: true, fullName: true, role: true } },
        facility: { select: { id: true, name: true, code: true } },
      },
    });
    if (!record) throw new NotFoundException('Medical record not found');
    if (actor.role === Role.PATIENT) {
      if (record.patientId !== actor.patientId) {
        throw new ForbiddenException('Cannot access another patient');
      }
    } else if (actor.role !== Role.SUPER_ADMIN) {
      if (!actor.facilityId || record.facilityId !== actor.facilityId) {
        throw new ForbiddenException('Cannot access record from another facility');
      }
    }
    return record;
  }

  async listPrescriptions(
    actor: AuthUser,
    filters: { patientId?: string; medicalRecordId?: string },
  ) {
    if (actor.role === Role.PATIENT) {
      if (!actor.patientId) throw new ForbiddenException('Patient profile not found');
      if (filters.patientId && filters.patientId !== actor.patientId) {
        throw new ForbiddenException('Cannot access another patient');
      }
      return this.prisma.prescription.findMany({
        where: {
          deletedAt: null,
          patientId: actor.patientId,
          ...(filters.medicalRecordId
            ? { medicalRecordId: filters.medicalRecordId }
            : {}),
        },
        orderBy: { createdAt: 'desc' },
      });
    }
    const facilityId = this.facilityScope(actor);
    return this.prisma.prescription.findMany({
      where: {
        deletedAt: null,
        ...(facilityId ? { patient: { facilityId } } : {}),
        ...(filters.patientId ? { patientId: filters.patientId } : {}),
        ...(filters.medicalRecordId
          ? { medicalRecordId: filters.medicalRecordId }
          : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: 200,
    });
  }

  async todayConsultations(
    actor: AuthUser,
    date?: string,
    tzOffset?: string,
  ) {
    const facilityId = this.facilityScope(actor);
    const tz = Number.isFinite(Number(tzOffset)) ? Number(tzOffset) : 0;
    const localDate = date ?? localTodayString(tz);
    const { start, end } = localDayRangeUtc(localDate, tz);
    const consultations = await this.prisma.medicalRecord.findMany({
      where: {
        deletedAt: null,
        createdAt: { gte: start, lt: end },
        ...(facilityId ? { facilityId } : {}),
      },
      include: {
        patient: { select: { id: true, fullName: true, birthDate: true } },
        examiner: { select: { id: true, fullName: true, role: true } },
        prescriptions: true,
      },
      orderBy: { createdAt: 'desc' },
    });
    return { date: localDate, tzOffsetMinutes: tz, consultations };
  }
}

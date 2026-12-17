import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { NotificationType, Prisma, Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { isTimeString, parseDateOnly } from '../common/date.util';
import { PrismaService } from '../prisma/prisma.service';
import {
  SyncPullDto,
  SyncPushChangeDto,
  SyncPushDto,
  SyncResource,
} from './dto/sync.dto';

const PATIENT_RESOURCES: SyncResource[] = [
  SyncResource.PATIENTS,
  SyncResource.MEDICAL_RECORDS,
  SyncResource.PRESCRIPTIONS,
  SyncResource.NOTIFICATIONS,
];

const ALL_RESOURCES: SyncResource[] = [
  ...PATIENT_RESOURCES,
  SyncResource.MEDICINE_STOCKS,
  SyncResource.DOCTOR_SCHEDULES,
  SyncResource.USERS,
];

function allowedResources(role: Role): SyncResource[] {
  if (role === Role.PATIENT) return PATIENT_RESOURCES;
  return ALL_RESOURCES;
}

function requireString(
  data: Record<string, unknown> | undefined,
  field: string,
): string {
  const value = data?.[field];
  if (typeof value !== 'string' || value.trim() === '') {
    throw new BadRequestException(`data.${field} is required`);
  }
  return value.trim();
}

function optionalString(
  data: Record<string, unknown> | undefined,
  field: string,
): string | null | undefined {
  if (!data || !(field in data)) return undefined;
  const value = data[field];
  if (value === null || value === undefined) return null;
  if (typeof value !== 'string') {
    throw new BadRequestException(`data.${field} must be a string`);
  }
  return value;
}

function optionalInt(
  data: Record<string, unknown> | undefined,
  field: string,
  min?: number,
): number | null | undefined {
  if (!data || !(field in data)) return undefined;
  const value = data[field];
  if (value === null || value === undefined) return null;
  if (typeof value !== 'number' || !Number.isInteger(value)) {
    throw new BadRequestException(`data.${field} must be an integer`);
  }
  if (min !== undefined && value < min) {
    throw new BadRequestException(`data.${field} must be >= ${min}`);
  }
  return value;
}

function requireInt(
  data: Record<string, unknown> | undefined,
  field: string,
  min?: number,
): number {
  const value = optionalInt(data, field, min);
  if (value === undefined || value === null) {
    throw new BadRequestException(`data.${field} is required`);
  }
  return value;
}

function optionalNumber(
  data: Record<string, unknown> | undefined,
  field: string,
  minExclusive?: number,
): number | null | undefined {
  if (!data || !(field in data)) return undefined;
  const value = data[field];
  if (value === null || value === undefined) return null;
  if (typeof value !== 'number' || Number.isNaN(value)) {
    throw new BadRequestException(`data.${field} must be a number`);
  }
  if (minExclusive !== undefined && value <= minExclusive) {
    throw new BadRequestException(`data.${field} must be > ${minExclusive}`);
  }
  return value;
}

function optionalDate(
  data: Record<string, unknown> | undefined,
  field: string,
): Date | null | undefined {
  if (!data || !(field in data)) return undefined;
  const value = data[field];
  if (value === null || value === undefined || value === '') return null;
  if (typeof value !== 'string') {
    throw new BadRequestException(`data.${field} must be a date string`);
  }
  return parseDateOnly(value);
}

function optionalDateTime(
  data: Record<string, unknown> | undefined,
  field: string,
): Date | null | undefined {
  if (!data || !(field in data)) return undefined;
  const value = data[field];
  if (value === null || value === undefined || value === '') return null;
  if (typeof value !== 'string') {
    throw new BadRequestException(`data.${field} must be an ISO timestamp`);
  }
  const parsed = new Date(value);
  if (Number.isNaN(parsed.getTime())) {
    throw new BadRequestException(`data.${field} is not a valid timestamp`);
  }
  return parsed;
}

export interface PushResult {
  resource: SyncResource;
  clientId: string;
  status: 'created' | 'updated' | 'deleted' | 'skipped';
  serverId?: string;
  syncVersion?: number;
}

@Injectable()
export class SyncService {
  constructor(private readonly prisma: PrismaService) {}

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

  private resolveCreateFacility(actor: AuthUser, data?: Record<string, unknown>) {
    if (actor.role !== Role.SUPER_ADMIN && actor.role !== Role.HOSPITAL_ADMIN) {
      throw new ForbiddenException('Only admins can perform this sync operation');
    }
    if (actor.role === Role.SUPER_ADMIN) {
      const facilityId = optionalString(data, 'facilityId');
      if (!facilityId) {
        throw new BadRequestException('data.facilityId is required for SUPER_ADMIN');
      }
      return facilityId;
    }
    if (!actor.facilityId) {
      throw new ForbiddenException('Account is not assigned to a facility');
    }
    const requested = optionalString(data, 'facilityId');
    if (requested && requested !== actor.facilityId) {
      throw new ForbiddenException('Cannot write data for another facility');
    }
    return actor.facilityId;
  }

  async pull(actor: AuthUser, dto: SyncPullDto) {
    const allowed = allowedResources(actor.role);
    const requested = dto.resource
      ? [dto.resource]
      : allowed.filter((r) => allowed.includes(r));
    for (const resource of requested) {
      if (!allowed.includes(resource)) {
        throw new ForbiddenException(`Resource ${resource} is not available`);
      }
    }
    const since = dto.since ? new Date(dto.since) : null;
    if (dto.since && (!since || Number.isNaN(since.getTime()))) {
      throw new BadRequestException('Invalid since timestamp');
    }
    const sinceFilter = since ? { updatedAt: { gt: since } } : {};
    const changes: Record<string, unknown[]> = {};

    const facilityId =
      actor.role === Role.PATIENT
        ? null
        : this.facilityScope(actor, dto.facilityId);

    for (const resource of requested) {
      changes[resource] = await this.pullResource(
        actor,
        resource,
        facilityId,
        sinceFilter,
      );
    }

    return {
      serverTime: new Date().toISOString(),
      changes,
    };
  }

  private async pullResource(
    actor: AuthUser,
    resource: SyncResource,
    facilityId: string | null,
    sinceFilter: { updatedAt?: { gt: Date } },
  ): Promise<unknown[]> {
    if (actor.role === Role.PATIENT) {
      if (!actor.patientId) return [];
      if (resource === SyncResource.PATIENTS) {
        return this.prisma.patient.findMany({
          where: { id: actor.patientId, ...sinceFilter },
          orderBy: { updatedAt: 'asc' },
        });
      }
      if (resource === SyncResource.MEDICAL_RECORDS) {
        return this.prisma.medicalRecord.findMany({
          where: { patientId: actor.patientId, ...sinceFilter },
          include: { prescriptions: true },
          orderBy: { updatedAt: 'asc' },
        });
      }
      if (resource === SyncResource.PRESCRIPTIONS) {
        return this.prisma.prescription.findMany({
          where: { patientId: actor.patientId, ...sinceFilter },
          orderBy: { updatedAt: 'asc' },
        });
      }
      if (resource === SyncResource.NOTIFICATIONS) {
        return this.prisma.notification.findMany({
          where: { patientId: actor.patientId, ...sinceFilter },
          orderBy: { updatedAt: 'asc' },
        });
      }
      return [];
    }

    switch (resource) {
      case SyncResource.PATIENTS:
        return this.prisma.patient.findMany({
          where: {
            ...(facilityId ? { facilityId } : {}),
            ...sinceFilter,
          },
          orderBy: { updatedAt: 'asc' },
        });
      case SyncResource.MEDICAL_RECORDS:
        return this.prisma.medicalRecord.findMany({
          where: {
            ...(facilityId ? { facilityId } : {}),
            ...sinceFilter,
          },
          include: { prescriptions: true },
          orderBy: { updatedAt: 'asc' },
        });
      case SyncResource.PRESCRIPTIONS:
        return this.prisma.prescription.findMany({
          where: {
            ...(facilityId ? { patient: { facilityId } } : {}),
            ...sinceFilter,
          },
          orderBy: { updatedAt: 'asc' },
        });
      case SyncResource.NOTIFICATIONS:
        return this.prisma.notification.findMany({
          where: {
            ...(facilityId ? { patient: { facilityId } } : {}),
            ...sinceFilter,
          },
          orderBy: { updatedAt: 'asc' },
        });
      case SyncResource.USERS:
        return this.prisma.user.findMany({
          where: {
            role: { not: Role.PATIENT },
            ...(facilityId ? { facilityId } : {}),
            ...sinceFilter,
          },
          select: {
            id: true,
            email: true,
            username: true,
            fullName: true,
            role: true,
            facilityId: true,
            phone: true,
            medicalLicenseNo: true,
            isActive: true,
            clientId: true,
            syncVersion: true,
            createdAt: true,
            updatedAt: true,
            deletedAt: true,
          },
          orderBy: { updatedAt: 'asc' },
        });
      case SyncResource.MEDICINE_STOCKS:
        return this.prisma.medicineStock.findMany({
          where: {
            ...(facilityId ? { facilityId } : {}),
            ...sinceFilter,
          },
          orderBy: { updatedAt: 'asc' },
        });
      case SyncResource.DOCTOR_SCHEDULES:
        return this.prisma.doctorSchedule.findMany({
          where: {
            ...(facilityId ? { facilityId } : {}),
            ...sinceFilter,
          },
          orderBy: { updatedAt: 'asc' },
        });
      default:
        return [];
    }
  }

  async push(actor: AuthUser, dto: SyncPushDto) {
    if (!dto.changes || dto.changes.length === 0) {
      return { serverTime: new Date().toISOString(), results: [] };
    }
    const allowed = allowedResources(actor.role);
    for (const change of dto.changes) {
      if (!allowed.includes(change.resource)) {
        throw new ForbiddenException(`Resource ${change.resource} is not available`);
      }
    }

    const results = await this.prisma.$transaction(async (tx) => {
      const txResults: PushResult[] = [];
      for (const change of dto.changes) {
        txResults.push(await this.processChange(tx, actor, change));
      }
      return txResults;
    });

    return { serverTime: new Date().toISOString(), results };
  }

  private async processChange(
    tx: Prisma.TransactionClient,
    actor: AuthUser,
    change: SyncPushChangeDto,
  ): Promise<PushResult> {
    const operation = change.operation ?? 'upsert';
    const incomingUpdatedAt = change.updatedAt
      ? new Date(change.updatedAt)
      : null;
    if (incomingUpdatedAt && Number.isNaN(incomingUpdatedAt.getTime())) {
      throw new BadRequestException('Invalid change updatedAt');
    }

    if (
      operation === 'delete' &&
      (change.resource === SyncResource.MEDICAL_RECORDS ||
        change.resource === SyncResource.PRESCRIPTIONS)
    ) {
      throw new ForbiddenException('Medical records and prescriptions are append-only');
    }

    switch (change.resource) {
      case SyncResource.PATIENTS:
        return this.pushPatient(tx, actor, change, operation, incomingUpdatedAt);
      case SyncResource.MEDICAL_RECORDS:
        return this.pushMedicalRecord(
          tx,
          actor,
          change,
          operation,
          incomingUpdatedAt,
        );
      case SyncResource.PRESCRIPTIONS:
        return this.pushPrescription(
          tx,
          actor,
          change,
          operation,
          incomingUpdatedAt,
        );
      case SyncResource.NOTIFICATIONS:
        return this.pushNotification(
          tx,
          actor,
          change,
          operation,
          incomingUpdatedAt,
        );
      case SyncResource.MEDICINE_STOCKS:
        return this.pushMedicineStock(
          tx,
          actor,
          change,
          operation,
          incomingUpdatedAt,
        );
      case SyncResource.DOCTOR_SCHEDULES:
        return this.pushDoctorSchedule(
          tx,
          actor,
          change,
          operation,
          incomingUpdatedAt,
        );
      case SyncResource.USERS:
        throw new ForbiddenException('Users are managed by the server only');
      default:
        throw new BadRequestException('Unsupported sync resource');
    }
  }

  private async pushPatient(
    tx: Prisma.TransactionClient,
    actor: AuthUser,
    change: SyncPushChangeDto,
    operation: 'upsert' | 'delete',
    incomingUpdatedAt: Date | null,
  ): Promise<PushResult> {
    if (actor.role !== Role.HOSPITAL_ADMIN && actor.role !== Role.SUPER_ADMIN) {
      throw new ForbiddenException('Only admins can sync patient changes');
    }
    const existing = await tx.patient.findFirst({
      where: {
        OR: [
          { clientId: change.clientId },
          ...(change.serverId ? [{ id: change.serverId }] : []),
        ],
      },
    });
    if (existing) {
      this.assertFacilityAccess(actor, existing.facilityId);
      if (operation === 'delete') {
        if (existing.deletedAt) {
          return {
            resource: change.resource,
            clientId: change.clientId,
            status: 'skipped',
            serverId: existing.id,
            syncVersion: existing.syncVersion,
          };
        }
        const deleted = await tx.patient.update({
          where: { id: existing.id },
          data: {
            deletedAt: new Date(),
            syncVersion: { increment: 1 },
          },
        });
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'deleted',
          serverId: deleted.id,
          syncVersion: deleted.syncVersion,
        };
      }
      if (!incomingUpdatedAt || incomingUpdatedAt <= existing.updatedAt) {
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'skipped',
          serverId: existing.id,
          syncVersion: existing.syncVersion,
        };
      }
      const data = change.data ?? {};
      const updateData: Prisma.PatientUpdateInput = {
        syncVersion: { increment: 1 },
      };
      const fullName = optionalString(data, 'fullName');
      if (fullName !== undefined) {
        if (fullName === null || fullName.trim() === '') {
          throw new BadRequestException('data.fullName cannot be empty');
        }
        updateData.fullName = fullName.trim();
      }
      const birthDate = optionalDate(data, 'birthDate');
      if (birthDate !== undefined) {
        updateData.birthDate = birthDate;
        updateData.birthYear = birthDate ? birthDate.getUTCFullYear() : null;
      }
      const textFields = [
        'gender',
        'bloodType',
        'allergies',
        'municipality',
        'postu',
        'suco',
        'aldeia',
        'phone',
        'fingerprintToken',
      ] as const;
      for (const field of textFields) {
        const val = optionalString(data, field);
        if (val !== undefined) {
          (updateData as Record<string, unknown>)[field] = val;
        }
      }
      const updated = await tx.patient.update({
        where: { id: existing.id },
        data: updateData,
      });
      return {
        resource: change.resource,
        clientId: change.clientId,
        status: 'updated',
        serverId: updated.id,
        syncVersion: updated.syncVersion,
      };
    }

    if (operation === 'delete') {
      return {
        resource: change.resource,
        clientId: change.clientId,
        status: 'skipped',
      };
    }
    const data = change.data ?? {};
    const facilityId =
      actor.role === Role.SUPER_ADMIN &&
      !optionalString(data, 'facilityId')
        ? null
        : this.resolveCreateFacility(actor, data);
    const birthDate = optionalDate(data, 'birthDate') ?? null;
    if (birthDate && birthDate.getTime() > Date.now()) {
      throw new BadRequestException('birthDate cannot be in the future');
    }
    const created = await tx.patient.create({
      data: {
        clientId: change.clientId,
        facilityId,
        fullName: requireString(data, 'fullName'),
        birthDate,
        birthYear: birthDate ? birthDate.getUTCFullYear() : null,
        gender: optionalString(data, 'gender') ?? null,
        bloodType: optionalString(data, 'bloodType') ?? null,
        allergies: optionalString(data, 'allergies') ?? null,
        municipality: optionalString(data, 'municipality') ?? null,
        postu: optionalString(data, 'postu') ?? null,
        suco: optionalString(data, 'suco') ?? null,
        aldeia: optionalString(data, 'aldeia') ?? null,
        phone: optionalString(data, 'phone') ?? null,
        fingerprintToken: optionalString(data, 'fingerprintToken') ?? null,
      },
    });
    return {
      resource: change.resource,
      clientId: change.clientId,
      status: 'created',
      serverId: created.id,
      syncVersion: created.syncVersion,
    };
  }

  private async pushMedicalRecord(
    tx: Prisma.TransactionClient,
    actor: AuthUser,
    change: SyncPushChangeDto,
    operation: 'upsert' | 'delete',
    incomingUpdatedAt: Date | null,
  ): Promise<PushResult> {
    if (
      actor.role !== Role.DOCTOR &&
      actor.role !== Role.NURSE &&
      actor.role !== Role.MIDWIFE
    ) {
      throw new ForbiddenException('Only medical staff can sync medical records');
    }
    if (!actor.facilityId) {
      throw new ForbiddenException('Account is not assigned to a facility');
    }
    const existing = await tx.medicalRecord.findFirst({
      where: {
        OR: [
          { clientId: change.clientId },
          ...(change.serverId ? [{ id: change.serverId }] : []),
        ],
      },
    });
    if (existing) {
      this.assertFacilityAccess(actor, existing.facilityId);
      if (operation === 'delete') {
        throw new ForbiddenException('Medical records are append-only');
      }
      if (incomingUpdatedAt && incomingUpdatedAt > existing.updatedAt) {
        throw new ForbiddenException('Medical records are append-only');
      }
      return {
        resource: change.resource,
        clientId: change.clientId,
        status: 'skipped',
        serverId: existing.id,
        syncVersion: existing.syncVersion,
      };
    }
    if (operation === 'delete') {
      return { resource: change.resource, clientId: change.clientId, status: 'skipped' };
    }
    const data = change.data ?? {};
    const patientId = requireString(data, 'patientId');
    const patient = await tx.patient.findFirst({
      where: { id: patientId, deletedAt: null },
    });
    if (!patient) throw new NotFoundException('Patient not found');
    if (patient.facilityId !== actor.facilityId) {
      throw new ForbiddenException('Patient belongs to another facility');
    }
    const facility = await tx.facility.findUnique({
      where: { id: actor.facilityId },
    });
    if (!facility) throw new NotFoundException('Facility not found');

    const diagnosis = optionalString(data, 'assessmentDiagnosis') ?? null;
    const plan = optionalString(data, 'treatmentPlan') ?? null;
    if (
      actor.role !== Role.DOCTOR &&
      ((diagnosis && diagnosis.trim() !== '') || (plan && plan.trim() !== ''))
    ) {
      throw new ForbiddenException(
        'Nurse/midwife cannot write assessment or plan',
      );
    }
    const nextCheckup = optionalDate(data, 'nextCheckupDate') ?? null;
    const created = await tx.medicalRecord.create({
      data: {
        clientId: change.clientId,
        patientId: patient.id,
        examinerId: actor.id,
        examinerName: actor.fullName,
        examinerRole: actor.role,
        facilityId: facility.id,
        facilityName: facility.name,
        subjective: requireString(data, 'subjective'),
        bloodPressureSystolic: optionalInt(data, 'bloodPressureSystolic', 1) ?? null,
        bloodPressureDiastolic:
          optionalInt(data, 'bloodPressureDiastolic', 1) ?? null,
        temperature: optionalNumber(data, 'temperature', 0) ?? null,
        weight: optionalNumber(data, 'weight', 0) ?? null,
        pulse: optionalInt(data, 'pulse', 1) ?? null,
        assessmentDiagnosis: diagnosis,
        treatmentPlan: plan,
        nextCheckupDate: nextCheckup,
      },
    });
    return {
      resource: change.resource,
      clientId: change.clientId,
      status: 'created',
      serverId: created.id,
      syncVersion: created.syncVersion,
    };
  }

  private async pushPrescription(
    tx: Prisma.TransactionClient,
    actor: AuthUser,
    change: SyncPushChangeDto,
    operation: 'upsert' | 'delete',
    incomingUpdatedAt: Date | null,
  ): Promise<PushResult> {
    if (actor.role !== Role.DOCTOR) {
      throw new ForbiddenException('Only doctors can sync prescriptions');
    }
    if (!actor.facilityId) {
      throw new ForbiddenException('Account is not assigned to a facility');
    }
    const existing = await tx.prescription.findFirst({
      where: {
        OR: [
          { clientId: change.clientId },
          ...(change.serverId ? [{ id: change.serverId }] : []),
        ],
      },
      include: { patient: { select: { facilityId: true } } },
    });
    if (existing) {
      this.assertFacilityAccess(actor, existing.patient.facilityId);
      if (operation === 'delete') {
        throw new ForbiddenException('Prescriptions are append-only');
      }
      if (incomingUpdatedAt && incomingUpdatedAt > existing.updatedAt) {
        throw new ForbiddenException('Prescriptions are append-only');
      }
      return {
        resource: change.resource,
        clientId: change.clientId,
        status: 'skipped',
        serverId: existing.id,
        syncVersion: existing.syncVersion,
      };
    }
    if (operation === 'delete') {
      return { resource: change.resource, clientId: change.clientId, status: 'skipped' };
    }
    const data = change.data ?? {};
    const medicalRecordId = requireString(data, 'medicalRecordId');
    const record = await tx.medicalRecord.findFirst({
      where: { id: medicalRecordId, deletedAt: null },
    });
    if (!record) throw new NotFoundException('Medical record not found');
    if (record.facilityId !== actor.facilityId) {
      throw new ForbiddenException('Medical record belongs to another facility');
    }
    const startDate = optionalDate(data, 'startDate');
    if (!startDate) throw new BadRequestException('data.startDate is required');
    const reminderTimesRaw = data.reminderTimes;
    if (
      reminderTimesRaw !== undefined &&
      reminderTimesRaw !== null &&
      (!Array.isArray(reminderTimesRaw) ||
        reminderTimesRaw.some(
          (t) => typeof t !== 'string' || !isTimeString(t),
        ))
    ) {
      throw new BadRequestException('data.reminderTimes must be an array of HH:mm');
    }
    const created = await tx.prescription.create({
      data: {
        clientId: change.clientId,
        medicalRecordId: record.id,
        patientId: record.patientId,
        medicineName: requireString(data, 'medicineName'),
        dosage: requireString(data, 'dosage'),
        frequencyPerDay: requireInt(data, 'frequencyPerDay', 1),
        durationDays: requireInt(data, 'durationDays', 1),
        reminderTimes:
          reminderTimesRaw === undefined || reminderTimesRaw === null
            ? Prisma.JsonNull
            : (reminderTimesRaw as string[]),
        startDate,
      },
    });
    return {
      resource: change.resource,
      clientId: change.clientId,
      status: 'created',
      serverId: created.id,
      syncVersion: created.syncVersion,
    };
  }

  private async pushNotification(
    tx: Prisma.TransactionClient,
    actor: AuthUser,
    change: SyncPushChangeDto,
    operation: 'upsert' | 'delete',
    incomingUpdatedAt: Date | null,
  ): Promise<PushResult> {
    if (actor.role !== Role.PATIENT || !actor.patientId) {
      throw new ForbiddenException('Only patients can sync their notifications');
    }
    const existing = await tx.notification.findFirst({
      where: {
        OR: [
          { clientId: change.clientId },
          ...(change.serverId ? [{ id: change.serverId }] : []),
        ],
      },
    });
    if (existing) {
      if (existing.patientId !== actor.patientId) {
        throw new ForbiddenException('Cannot modify another user notification');
      }
      if (operation === 'delete') {
        if (existing.deletedAt) {
          return {
            resource: change.resource,
            clientId: change.clientId,
            status: 'skipped',
            serverId: existing.id,
            syncVersion: existing.syncVersion,
          };
        }
        const deleted = await tx.notification.update({
          where: { id: existing.id },
          data: { deletedAt: new Date(), syncVersion: { increment: 1 } },
        });
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'deleted',
          serverId: deleted.id,
          syncVersion: deleted.syncVersion,
        };
      }
      if (!incomingUpdatedAt || incomingUpdatedAt <= existing.updatedAt) {
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'skipped',
          serverId: existing.id,
          syncVersion: existing.syncVersion,
        };
      }
      const data = change.data ?? {};
      const isCompleted =
        typeof data.isCompleted === 'boolean'
          ? data.isCompleted
          : existing.isCompleted;
      const updated = await tx.notification.update({
        where: { id: existing.id },
        data: {
          isCompleted,
          completedAt: isCompleted
            ? existing.completedAt ?? new Date()
            : null,
          syncVersion: { increment: 1 },
        },
      });
      return {
        resource: change.resource,
        clientId: change.clientId,
        status: 'updated',
        serverId: updated.id,
        syncVersion: updated.syncVersion,
      };
    }
    if (operation === 'delete') {
      return { resource: change.resource, clientId: change.clientId, status: 'skipped' };
    }
    const data = change.data ?? {};
    const scheduledTime = optionalDateTime(data, 'scheduledTime');
    if (!scheduledTime) {
      throw new BadRequestException('data.scheduledTime is required');
    }
    const typeRaw = optionalString(data, 'type') ?? 'MEDICATION';
    const type =
      typeRaw.toUpperCase() === 'CHECKUP'
        ? NotificationType.CHECKUP
        : NotificationType.MEDICATION;
    const created = await tx.notification.create({
      data: {
        clientId: change.clientId,
        patientId: actor.patientId,
        userId: actor.id,
        type,
        title: requireString(data, 'title'),
        body: requireString(data, 'body'),
        scheduledTime,
        isCompleted:
          typeof data.isCompleted === 'boolean' ? data.isCompleted : false,
      },
    });
    return {
      resource: change.resource,
      clientId: change.clientId,
      status: 'created',
      serverId: created.id,
      syncVersion: created.syncVersion,
    };
  }

  private async pushMedicineStock(
    tx: Prisma.TransactionClient,
    actor: AuthUser,
    change: SyncPushChangeDto,
    operation: 'upsert' | 'delete',
    incomingUpdatedAt: Date | null,
  ): Promise<PushResult> {
    if (actor.role !== Role.HOSPITAL_ADMIN && actor.role !== Role.SUPER_ADMIN) {
      throw new ForbiddenException('Only admins can sync medicine stocks');
    }
    const existing = await tx.medicineStock.findFirst({
      where: {
        OR: [
          { clientId: change.clientId },
          ...(change.serverId ? [{ id: change.serverId }] : []),
        ],
      },
    });
    if (existing) {
      this.assertFacilityAccess(actor, existing.facilityId);
      if (operation === 'delete') {
        if (existing.deletedAt) {
          return {
            resource: change.resource,
            clientId: change.clientId,
            status: 'skipped',
            serverId: existing.id,
            syncVersion: existing.syncVersion,
          };
        }
        const deleted = await tx.medicineStock.update({
          where: { id: existing.id },
          data: { deletedAt: new Date(), syncVersion: { increment: 1 } },
        });
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'deleted',
          serverId: deleted.id,
          syncVersion: deleted.syncVersion,
        };
      }
      if (!incomingUpdatedAt || incomingUpdatedAt <= existing.updatedAt) {
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'skipped',
          serverId: existing.id,
          syncVersion: existing.syncVersion,
        };
      }
      const data = change.data ?? {};
      const updateData: Prisma.MedicineStockUpdateInput = {
        syncVersion: { increment: 1 },
      };
      const name = optionalString(data, 'medicineName');
      if (name !== undefined) {
        if (!name) throw new BadRequestException('data.medicineName cannot be empty');
        updateData.medicineName = name.trim();
      }
      const quantity = optionalInt(data, 'quantity', 0);
      if (quantity !== undefined) updateData.quantity = quantity as number;
      const unit = optionalString(data, 'unit');
      if (unit !== undefined) {
        if (!unit) throw new BadRequestException('data.unit cannot be empty');
        updateData.unit = unit.trim();
      }
      const minimumQuantity = optionalInt(data, 'minimumQuantity', 0);
      if (minimumQuantity !== undefined) {
        updateData.minimumQuantity = minimumQuantity as number;
      }
      const updated = await tx.medicineStock.update({
        where: { id: existing.id },
        data: updateData,
      });
      return {
        resource: change.resource,
        clientId: change.clientId,
        status: 'updated',
        serverId: updated.id,
        syncVersion: updated.syncVersion,
      };
    }
    if (operation === 'delete') {
      return { resource: change.resource, clientId: change.clientId, status: 'skipped' };
    }
    const facilityId = this.resolveCreateFacility(actor, change.data);
    const data = change.data ?? {};
    const created = await tx.medicineStock.create({
      data: {
        clientId: change.clientId,
        facilityId,
        medicineName: requireString(data, 'medicineName'),
        quantity: requireInt(data, 'quantity', 0),
        unit: requireString(data, 'unit'),
        minimumQuantity: optionalInt(data, 'minimumQuantity', 0) ?? 0,
      },
    });
    return {
      resource: change.resource,
      clientId: change.clientId,
      status: 'created',
      serverId: created.id,
      syncVersion: created.syncVersion,
    };
  }

  private async pushDoctorSchedule(
    tx: Prisma.TransactionClient,
    actor: AuthUser,
    change: SyncPushChangeDto,
    operation: 'upsert' | 'delete',
    incomingUpdatedAt: Date | null,
  ): Promise<PushResult> {
    if (actor.role !== Role.HOSPITAL_ADMIN && actor.role !== Role.SUPER_ADMIN) {
      throw new ForbiddenException('Only admins can sync doctor schedules');
    }
    const existing = await tx.doctorSchedule.findFirst({
      where: {
        OR: [
          { clientId: change.clientId },
          ...(change.serverId ? [{ id: change.serverId }] : []),
        ],
      },
    });
    if (existing) {
      this.assertFacilityAccess(actor, existing.facilityId);
      if (operation === 'delete') {
        if (existing.deletedAt) {
          return {
            resource: change.resource,
            clientId: change.clientId,
            status: 'skipped',
            serverId: existing.id,
            syncVersion: existing.syncVersion,
          };
        }
        const deleted = await tx.doctorSchedule.update({
          where: { id: existing.id },
          data: { deletedAt: new Date(), syncVersion: { increment: 1 } },
        });
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'deleted',
          serverId: deleted.id,
          syncVersion: deleted.syncVersion,
        };
      }
      if (!incomingUpdatedAt || incomingUpdatedAt <= existing.updatedAt) {
        return {
          resource: change.resource,
          clientId: change.clientId,
          status: 'skipped',
          serverId: existing.id,
          syncVersion: existing.syncVersion,
        };
      }
      const data = change.data ?? {};
      const updateData: Prisma.DoctorScheduleUpdateInput = {
        syncVersion: { increment: 1 },
      };
      const scheduleDate = optionalDate(data, 'scheduleDate');
      if (scheduleDate !== undefined) {
        if (!scheduleDate) throw new BadRequestException('data.scheduleDate required');
        updateData.scheduleDate = scheduleDate;
      }
      const startTime = optionalString(data, 'startTime');
      if (startTime !== undefined) {
        if (!startTime || !isTimeString(startTime)) {
          throw new BadRequestException('data.startTime must use HH:mm');
        }
        updateData.startTime = startTime;
      }
      const endTime = optionalString(data, 'endTime');
      if (endTime !== undefined) {
        if (!endTime || !isTimeString(endTime)) {
          throw new BadRequestException('data.endTime must use HH:mm');
        }
        updateData.endTime = endTime;
      }
      const nextStart = startTime ?? existing.startTime;
      const nextEnd = endTime ?? existing.endTime;
      if (nextStart >= nextEnd) {
        throw new BadRequestException('startTime must be earlier than endTime');
      }
      if (typeof data.isPresent === 'boolean') updateData.isPresent = data.isPresent;
      const updated = await tx.doctorSchedule.update({
        where: { id: existing.id },
        data: updateData,
      });
      return {
        resource: change.resource,
        clientId: change.clientId,
        status: 'updated',
        serverId: updated.id,
        syncVersion: updated.syncVersion,
      };
    }
    if (operation === 'delete') {
      return { resource: change.resource, clientId: change.clientId, status: 'skipped' };
    }
    const facilityId = this.resolveCreateFacility(actor, change.data);
    const data = change.data ?? {};
    const doctorId = requireString(data, 'doctorId');
    const doctor = await tx.user.findFirst({
      where: { id: doctorId, role: Role.DOCTOR, deletedAt: null },
    });
    if (!doctor) throw new BadRequestException('Doctor not found');
    if (doctor.facilityId !== facilityId) {
      throw new BadRequestException('Doctor is not assigned to this facility');
    }
    const scheduleDate = optionalDate(data, 'scheduleDate');
    if (!scheduleDate) throw new BadRequestException('data.scheduleDate is required');
    const startTime = requireString(data, 'startTime');
    const endTime = requireString(data, 'endTime');
    if (!isTimeString(startTime) || !isTimeString(endTime)) {
      throw new BadRequestException('startTime and endTime must use HH:mm');
    }
    if (startTime >= endTime) {
      throw new BadRequestException('startTime must be earlier than endTime');
    }
    const created = await tx.doctorSchedule.create({
      data: {
        clientId: change.clientId,
        facilityId,
        doctorId,
        scheduleDate,
        startTime,
        endTime,
        isPresent: typeof data.isPresent === 'boolean' ? data.isPresent : false,
      },
    });
    return {
      resource: change.resource,
      clientId: change.clientId,
      status: 'created',
      serverId: created.id,
      syncVersion: created.syncVersion,
    };
  }

  private assertFacilityAccess(actor: AuthUser, facilityId: string | null) {
    if (actor.role === Role.SUPER_ADMIN) return;
    if (!actor.facilityId || facilityId !== actor.facilityId) {
      throw new ForbiddenException('Cannot access data from another facility');
    }
  }
}

import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { AuditService } from '../common/audit.service';
import {
  localDayRangeUtc,
  localTodayString,
  parseDateOnly,
} from '../common/date.util';
import { PrismaService } from '../prisma/prisma.service';
import {
  CreatePatientDto,
  PatientListQueryDto,
  UpdatePatientDto,
} from './dto/patient.dto';

@Injectable()
export class PatientsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  private resolveFacilityScope(
    actor: AuthUser,
    requestedFacilityId?: string,
  ): string | null {
    if (actor.role === Role.SUPER_ADMIN) {
      return requestedFacilityId ?? null;
    }
    if (!actor.facilityId) {
      throw new ForbiddenException('Account is not assigned to a facility');
    }
    if (requestedFacilityId && requestedFacilityId !== actor.facilityId) {
      throw new ForbiddenException('Cannot access another facility');
    }
    return actor.facilityId;
  }

  async list(actor: AuthUser, query: PatientListQueryDto) {
    const facilityId = this.resolveFacilityScope(actor, query.facilityId);
    const limit = Math.min(Math.max(Number(query.limit ?? 50) || 50, 1), 100);
    let birthYearFilter: Prisma.PatientWhereInput | null = null;
    if (query.birthYear) {
      const year = Number(query.birthYear);
      if (!Number.isInteger(year) || year < 1900 || year > 2200) {
        throw new BadRequestException('Invalid birthYear filter');
      }
      birthYearFilter = {
        OR: [
          { birthYear: year },
          {
            birthDate: {
              gte: new Date(Date.UTC(year, 0, 1)),
              lt: new Date(Date.UTC(year + 1, 0, 1)),
            },
          },
        ],
      };
    }
    return this.prisma.patient.findMany({
      where: {
        deletedAt: null,
        ...(facilityId ? { facilityId } : {}),
        ...(query.search
          ? { fullName: { contains: query.search, mode: 'insensitive' } }
          : {}),
        ...(birthYearFilter ?? {}),
      },
      include: {
        facility: { select: { id: true, name: true, code: true } },
      },
      orderBy: { fullName: 'asc' },
      take: limit,
    });
  }

  async stats(actor: AuthUser, requestedFacilityId?: string) {
    const facilityId = this.resolveFacilityScope(actor, requestedFacilityId);
    const totalPatients = await this.prisma.patient.count({
      where: {
        deletedAt: null,
        ...(facilityId ? { facilityId } : {}),
      },
    });
    return { totalPatients, facilityId };
  }

  async todayConsultations(
    actor: AuthUser,
    date?: string,
    tzOffset?: string,
  ) {
    const facilityId = this.resolveFacilityScope(actor);
    const tz = Number.isFinite(Number(tzOffset)) ? Number(tzOffset) : 0;
    const localDate = date ?? localTodayString(tz);
    const { start, end } = localDayRangeUtc(localDate, tz);
    const records = await this.prisma.medicalRecord.findMany({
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
    return { date: localDate, tzOffsetMinutes: tz, consultations: records };
  }

  async me(actor: AuthUser) {
    if (!actor.patientId) {
      throw new NotFoundException('Patient profile not found for this account');
    }
    const patient = await this.prisma.patient.findFirst({
      where: { id: actor.patientId, deletedAt: null },
      include: { facility: { select: { id: true, name: true, code: true } } },
    });
    if (!patient) throw new NotFoundException('Patient profile not found');
    return patient;
  }

  async findOne(actor: AuthUser, id: string) {
    if (actor.role === Role.PATIENT) {
      if (actor.patientId !== id) {
        throw new ForbiddenException('Cannot access another patient');
      }
    } else {
      this.resolveFacilityScope(actor);
    }
    const patient = await this.prisma.patient.findFirst({
      where: { id, deletedAt: null },
      include: { facility: { select: { id: true, name: true, code: true } } },
    });
    if (!patient) throw new NotFoundException('Patient not found');
    if (actor.role !== Role.PATIENT && actor.role !== Role.SUPER_ADMIN) {
      if (patient.facilityId !== actor.facilityId) {
        throw new ForbiddenException('Cannot access patient from another facility');
      }
    }
    return patient;
  }

  async create(actor: AuthUser, dto: CreatePatientDto) {
    let facilityId: string;
    if (actor.role === Role.SUPER_ADMIN) {
      if (!dto.facilityId) {
        throw new BadRequestException('facilityId is required for SUPER_ADMIN');
      }
      await this.assertFacilityExists(dto.facilityId);
      facilityId = dto.facilityId;
    } else {
      if (!actor.facilityId) {
        throw new ForbiddenException('Account is not assigned to a facility');
      }
      if (dto.facilityId && dto.facilityId !== actor.facilityId) {
        throw new ForbiddenException('Cannot create a patient in another facility');
      }
      facilityId = actor.facilityId;
    }

    let birthDate: Date | null = null;
    if (dto.birthDate) {
      birthDate = parseDateOnly(dto.birthDate);
      if (birthDate.getTime() > Date.now()) {
        throw new BadRequestException('birthDate cannot be in the future');
      }
    }

    const patient = await this.prisma.patient.create({
      data: {
        facilityId,
        fullName: dto.fullName.trim(),
        birthDate,
        birthYear: birthDate ? birthDate.getUTCFullYear() : null,
        gender: dto.gender ?? null,
        bloodType: dto.bloodType ?? null,
        allergies: dto.allergies ?? null,
        municipality: dto.municipality ?? null,
        postu: dto.postu ?? null,
        suco: dto.suco ?? null,
        aldeia: dto.aldeia ?? null,
        phone: dto.phone ?? null,
        fingerprintToken: dto.fingerprintToken ?? null,
        clientId: dto.clientId ?? null,
      },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId,
      action: 'patient.create',
      resource: 'patient',
      resourceId: patient.id,
    });
    return patient;
  }

  async update(actor: AuthUser, id: string, dto: UpdatePatientDto) {
    this.resolveFacilityScope(actor);
    const existing = await this.prisma.patient.findFirst({
      where: { id, deletedAt: null },
    });
    if (!existing) throw new NotFoundException('Patient not found');
    if (
      actor.role !== Role.SUPER_ADMIN &&
      existing.facilityId !== actor.facilityId
    ) {
      throw new ForbiddenException('Cannot modify patient from another facility');
    }

    const data: Prisma.PatientUpdateInput = {
      syncVersion: { increment: 1 },
    };
    if (dto.fullName !== undefined) data.fullName = dto.fullName.trim();
    if (dto.birthDate !== undefined) {
      if (dto.birthDate === null || dto.birthDate === '') {
        data.birthDate = null;
        data.birthYear = null;
      } else {
        const parsed = parseDateOnly(dto.birthDate as string);
        if (parsed.getTime() > Date.now()) {
          throw new BadRequestException('birthDate cannot be in the future');
        }
        data.birthDate = parsed;
        data.birthYear = parsed.getUTCFullYear();
      }
    }
    if (dto.gender !== undefined) data.gender = dto.gender;
    if (dto.bloodType !== undefined) data.bloodType = dto.bloodType;
    if (dto.allergies !== undefined) data.allergies = dto.allergies;
    if (dto.municipality !== undefined) data.municipality = dto.municipality;
    if (dto.postu !== undefined) data.postu = dto.postu;
    if (dto.suco !== undefined) data.suco = dto.suco;
    if (dto.aldeia !== undefined) data.aldeia = dto.aldeia;
    if (dto.phone !== undefined) data.phone = dto.phone;
    if (dto.fingerprintToken !== undefined) {
      data.fingerprintToken = dto.fingerprintToken;
    }
    if (dto.facilityId !== undefined) {
      if (actor.role !== Role.SUPER_ADMIN) {
        if (dto.facilityId !== actor.facilityId) {
          throw new ForbiddenException('Cannot move patient to another facility');
        }
      } else {
        await this.assertFacilityExists(dto.facilityId);
        data.facility = { connect: { id: dto.facilityId } };
      }
    }

    const updated = await this.prisma.patient.update({
      where: { id },
      data,
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: updated.facilityId,
      action: 'patient.update',
      resource: 'patient',
      resourceId: id,
    });
    return updated;
  }

  async remove(actor: AuthUser, id: string) {
    this.resolveFacilityScope(actor);
    const existing = await this.prisma.patient.findFirst({
      where: { id, deletedAt: null },
    });
    if (!existing) throw new NotFoundException('Patient not found');
    if (
      actor.role !== Role.SUPER_ADMIN &&
      existing.facilityId !== actor.facilityId
    ) {
      throw new ForbiddenException('Cannot delete patient from another facility');
    }
    await this.prisma.patient.update({
      where: { id },
      data: { deletedAt: new Date(), syncVersion: { increment: 1 } },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: existing.facilityId,
      action: 'patient.delete',
      resource: 'patient',
      resourceId: id,
    });
    return { success: true };
  }

  private async assertFacilityExists(facilityId: string) {
    const facility = await this.prisma.facility.findFirst({
      where: { id: facilityId, deletedAt: null },
      select: { id: true },
    });
    if (!facility) throw new BadRequestException('Facility not found');
  }
}

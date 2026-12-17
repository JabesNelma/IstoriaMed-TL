import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { AuditService } from '../common/audit.service';
import { isTimeString, parseDateOnly } from '../common/date.util';
import { PrismaService } from '../prisma/prisma.service';
import {
  CreateDoctorScheduleDto,
  UpdateDoctorScheduleDto,
} from './dto/doctor-schedule.dto';

@Injectable()
export class DoctorSchedulesService {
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

  private async resolveCreateFacility(actor: AuthUser, facilityId?: string) {
    if (actor.role === Role.SUPER_ADMIN) {
      if (!facilityId) {
        throw new BadRequestException('facilityId is required for SUPER_ADMIN');
      }
      await this.assertFacility(facilityId);
      return facilityId;
    }
    if (!actor.facilityId) {
      throw new ForbiddenException('Account is not assigned to a facility');
    }
    if (facilityId && facilityId !== actor.facilityId) {
      throw new ForbiddenException('Cannot create schedule in another facility');
    }
    return actor.facilityId;
  }

  async list(
    actor: AuthUser,
    filters: {
      date?: string;
      fromTime?: string;
      toTime?: string;
      isPresent?: string;
      doctorId?: string;
      facilityId?: string;
    },
  ) {
    const scopedFacility = this.facilityScope(actor, filters.facilityId);
    if (filters.fromTime && !isTimeString(filters.fromTime)) {
      throw new BadRequestException('fromTime must use HH:mm format');
    }
    if (filters.toTime && !isTimeString(filters.toTime)) {
      throw new BadRequestException('toTime must use HH:mm format');
    }
    if (
      filters.fromTime &&
      filters.toTime &&
      filters.fromTime >= filters.toTime
    ) {
      throw new BadRequestException('fromTime must be earlier than toTime');
    }

    const where: Prisma.DoctorScheduleWhereInput = {
      deletedAt: null,
      ...(scopedFacility ? { facilityId: scopedFacility } : {}),
      ...(filters.doctorId ? { doctorId: filters.doctorId } : {}),
      ...(filters.date ? { scheduleDate: parseDateOnly(filters.date) } : {}),
    };
    if (filters.fromTime) {
      where.endTime = { gt: filters.fromTime };
    }
    if (filters.toTime) {
      where.startTime = { lt: filters.toTime };
    }
    if (filters.isPresent === 'true' || filters.isPresent === 'false') {
      where.isPresent = filters.isPresent === 'true';
    } else if (filters.isPresent !== undefined && filters.isPresent !== '') {
      throw new BadRequestException('isPresent must be true or false');
    }

    return this.prisma.doctorSchedule.findMany({
      where,
      include: {
        doctor: {
          select: {
            id: true,
            fullName: true,
            role: true,
            email: true,
            facilityId: true,
          },
        },
        facility: { select: { id: true, name: true, code: true } },
      },
      orderBy: [{ scheduleDate: 'asc' }, { startTime: 'asc' }],
    });
  }

  async create(actor: AuthUser, dto: CreateDoctorScheduleDto) {
    const facilityId = await this.resolveCreateFacility(actor, dto.facilityId);
    if (dto.startTime >= dto.endTime) {
      throw new BadRequestException('startTime must be earlier than endTime');
    }
    const scheduleDate = parseDateOnly(dto.scheduleDate);
    await this.assertDoctorInFacility(dto.doctorId, facilityId);
    await this.assertNoOverlap(
      dto.doctorId,
      scheduleDate,
      dto.startTime,
      dto.endTime,
    );
    const schedule = await this.prisma.doctorSchedule.create({
      data: {
        facilityId,
        doctorId: dto.doctorId,
        scheduleDate,
        startTime: dto.startTime,
        endTime: dto.endTime,
        isPresent: dto.isPresent ?? false,
        clientId: dto.clientId ?? null,
      },
      include: {
        doctor: { select: { id: true, fullName: true, role: true } },
      },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId,
      action: 'doctor_schedule.create',
      resource: 'doctor_schedule',
      resourceId: schedule.id,
    });
    return schedule;
  }

  async update(actor: AuthUser, id: string, dto: UpdateDoctorScheduleDto) {
    const schedule = await this.getScopedSchedule(actor, id);
    const facilityId = schedule.facilityId;
    const doctorId = dto.doctorId ?? schedule.doctorId;
    const scheduleDate = dto.scheduleDate
      ? parseDateOnly(dto.scheduleDate)
      : schedule.scheduleDate;
    const startTime = dto.startTime ?? schedule.startTime;
    const endTime = dto.endTime ?? schedule.endTime;
    if (startTime >= endTime) {
      throw new BadRequestException('startTime must be earlier than endTime');
    }
    if (dto.doctorId || dto.scheduleDate || dto.startTime || dto.endTime) {
      await this.assertDoctorInFacility(doctorId, facilityId);
      await this.assertNoOverlap(doctorId, scheduleDate, startTime, endTime, id);
    }
    if (dto.facilityId !== undefined && actor.role === Role.SUPER_ADMIN) {
      if (dto.facilityId !== facilityId) {
        await this.assertFacility(dto.facilityId);
        await this.assertDoctorInFacility(doctorId, dto.facilityId);
      }
    }

    const data: Prisma.DoctorScheduleUpdateInput = {
      syncVersion: { increment: 1 },
    };
    if (dto.doctorId) data.doctor = { connect: { id: dto.doctorId } };
    if (dto.scheduleDate) data.scheduleDate = scheduleDate;
    if (dto.startTime) data.startTime = dto.startTime;
    if (dto.endTime) data.endTime = dto.endTime;
    if (dto.isPresent !== undefined) data.isPresent = dto.isPresent;
    if (dto.facilityId !== undefined && actor.role === Role.SUPER_ADMIN) {
      data.facility = { connect: { id: dto.facilityId } };
    }
    const updated = await this.prisma.doctorSchedule.update({
      where: { id },
      data,
      include: {
        doctor: { select: { id: true, fullName: true, role: true } },
        facility: { select: { id: true, name: true, code: true } },
      },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: updated.facilityId,
      action: 'doctor_schedule.update',
      resource: 'doctor_schedule',
      resourceId: id,
    });
    return updated;
  }

  async remove(actor: AuthUser, id: string) {
    const schedule = await this.getScopedSchedule(actor, id);
    await this.prisma.doctorSchedule.update({
      where: { id },
      data: { deletedAt: new Date(), syncVersion: { increment: 1 } },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: schedule.facilityId,
      action: 'doctor_schedule.delete',
      resource: 'doctor_schedule',
      resourceId: id,
    });
    return { success: true };
  }

  private async getScopedSchedule(actor: AuthUser, id: string) {
    const schedule = await this.prisma.doctorSchedule.findFirst({
      where: { id, deletedAt: null },
    });
    if (!schedule) throw new NotFoundException('Doctor schedule not found');
    if (
      actor.role !== Role.SUPER_ADMIN &&
      schedule.facilityId !== actor.facilityId
    ) {
      throw new ForbiddenException('Cannot access schedule from another facility');
    }
    return schedule;
  }

  private async assertDoctorInFacility(doctorId: string, facilityId: string) {
    const doctor = await this.prisma.user.findFirst({
      where: {
        id: doctorId,
        role: Role.DOCTOR,
        deletedAt: null,
        isActive: true,
      },
      select: { id: true, facilityId: true },
    });
    if (!doctor) throw new BadRequestException('Doctor not found');
    if (doctor.facilityId !== facilityId) {
      throw new BadRequestException('Doctor is not assigned to this facility');
    }
  }

  private async assertNoOverlap(
    doctorId: string,
    scheduleDate: Date,
    startTime: string,
    endTime: string,
    excludeId?: string,
  ) {
    const conflict = await this.prisma.doctorSchedule.findFirst({
      where: {
        deletedAt: null,
        doctorId,
        scheduleDate,
        endTime: { gt: startTime },
        startTime: { lt: endTime },
        ...(excludeId ? { id: { not: excludeId } } : {}),
      },
    });
    if (conflict) {
      throw new ConflictException('Doctor already has an overlapping schedule');
    }
  }

  private async assertFacility(facilityId: string) {
    const facility = await this.prisma.facility.findFirst({
      where: { id: facilityId, deletedAt: null },
      select: { id: true },
    });
    if (!facility) throw new BadRequestException('Facility not found');
  }
}

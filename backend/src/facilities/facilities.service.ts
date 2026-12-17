import {
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { AuthUser } from '../common/auth-user';
import { AuditService } from '../common/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { CreateFacilityDto, UpdateFacilityDto } from './dto/facility.dto';

@Injectable()
export class FacilitiesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async list(actor: AuthUser) {
    const where =
      actor.role === 'SUPER_ADMIN'
        ? { deletedAt: null }
        : { deletedAt: null, id: actor.facilityId ?? '__none__' };
    return this.prisma.facility.findMany({
      where,
      orderBy: { name: 'asc' },
    });
  }

  async findOne(actor: AuthUser, id: string) {
    if (actor.role !== 'SUPER_ADMIN' && actor.facilityId !== id) {
      throw new NotFoundException('Facility not found');
    }
    const facility = await this.prisma.facility.findFirst({
      where: { id, deletedAt: null },
    });
    if (!facility) throw new NotFoundException('Facility not found');
    return facility;
  }

  async create(actor: AuthUser, dto: CreateFacilityDto) {
    const code = dto.code.trim().toUpperCase();
    const existing = await this.prisma.facility.findUnique({ where: { code } });
    if (existing) throw new ConflictException('Facility code already exists');
    const facility = await this.prisma.facility.create({
      data: {
        name: dto.name.trim(),
        code,
        address: dto.address ?? null,
        municipality: dto.municipality ?? null,
        phone: dto.phone ?? null,
        clientId: dto.clientId ?? null,
      },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: facility.id,
      action: 'facility.create',
      resource: 'facility',
      resourceId: facility.id,
    });
    return facility;
  }

  async update(actor: AuthUser, id: string, dto: UpdateFacilityDto) {
    const facility = await this.prisma.facility.findFirst({
      where: { id, deletedAt: null },
    });
    if (!facility) throw new NotFoundException('Facility not found');
    if (dto.code) {
      const code = dto.code.trim().toUpperCase();
      const conflict = await this.prisma.facility.findFirst({
        where: { code, id: { not: id } },
      });
      if (conflict) throw new ConflictException('Facility code already exists');
    }
    const updated = await this.prisma.facility.update({
      where: { id },
      data: {
        name: dto.name?.trim(),
        code: dto.code?.trim().toUpperCase(),
        address: dto.address,
        municipality: dto.municipality,
        phone: dto.phone,
        syncVersion: { increment: 1 },
      },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: id,
      action: 'facility.update',
      resource: 'facility',
      resourceId: id,
    });
    return updated;
  }

  async remove(actor: AuthUser, id: string) {
    const facility = await this.prisma.facility.findFirst({
      where: { id, deletedAt: null },
    });
    if (!facility) throw new NotFoundException('Facility not found');
    await this.prisma.facility.update({
      where: { id },
      data: { deletedAt: new Date(), syncVersion: { increment: 1 } },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: id,
      action: 'facility.delete',
      resource: 'facility',
      resourceId: id,
    });
    return { success: true };
  }
}

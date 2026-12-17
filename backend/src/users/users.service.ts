import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { AuthUser } from '../common/auth-user';
import { AuditService } from '../common/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { CreateUserDto, UpdateUserDto } from './dto/user.dto';

const SAFE_USER_SELECT = {
  id: true,
  email: true,
  username: true,
  fullName: true,
  role: true,
  facilityId: true,
  phone: true,
  medicalLicenseNo: true,
  isActive: true,
  createdAt: true,
  updatedAt: true,
  deletedAt: true,
  facility: { select: { id: true, name: true, code: true } },
} satisfies Prisma.UserSelect;

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async list(role?: Role, facilityId?: string) {
    return this.prisma.user.findMany({
      where: {
        deletedAt: null,
        ...(role ? { role } : {}),
        ...(facilityId ? { facilityId } : {}),
      },
      select: SAFE_USER_SELECT,
      orderBy: { createdAt: 'asc' },
    });
  }

  async listDoctors(actor: AuthUser, facilityId?: string) {
    const scopedFacility =
      actor.role === Role.SUPER_ADMIN ? facilityId : actor.facilityId ?? '__none__';
    return this.prisma.user.findMany({
      where: {
        role: Role.DOCTOR,
        deletedAt: null,
        isActive: true,
        ...(scopedFacility ? { facilityId: scopedFacility } : {}),
      },
      select: {
        id: true,
        fullName: true,
        email: true,
        username: true,
        role: true,
        facilityId: true,
      },
      orderBy: { fullName: 'asc' },
    });
  }

  async create(actor: AuthUser, dto: CreateUserDto) {
    if (dto.role === Role.PATIENT) {
      throw new ForbiddenException(
        'Patients cannot be created from staff management; use the patients endpoint',
      );
    }
    if (dto.facilityId) {
      await this.assertFacilityExists(dto.facilityId);
    }
    const email = dto.email.trim().toLowerCase();
    const username = dto.username.trim().toLowerCase();
    const existing = await this.prisma.user.findFirst({
      where: { OR: [{ email }, { username }] },
    });
    if (existing) throw new ConflictException('Email or username already exists');

    const passwordHash = await bcrypt.hash(dto.password, 12);
    const user = await this.prisma.user.create({
      data: {
        email,
        username,
        passwordHash,
        fullName: dto.fullName.trim(),
        role: dto.role,
        facilityId: dto.facilityId ?? null,
        phone: dto.phone ?? null,
        medicalLicenseNo: dto.medicalLicenseNo ?? null,
      },
      select: SAFE_USER_SELECT,
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: user.facilityId,
      action: 'user.create',
      resource: 'user',
      resourceId: user.id,
      metadata: { role: user.role },
    });
    return user;
  }

  async update(actor: AuthUser, id: string, dto: UpdateUserDto) {
    const user = await this.prisma.user.findFirst({
      where: { id, deletedAt: null },
    });
    if (!user) throw new NotFoundException('User not found');
    if (dto.role === Role.PATIENT) {
      throw new ForbiddenException('Cannot assign PATIENT role from staff management');
    }
    if (id === actor.id) {
      if (dto.role && dto.role !== user.role) {
        throw new BadRequestException('You cannot change your own role');
      }
      if (dto.isActive === false) {
        throw new BadRequestException('You cannot deactivate your own account');
      }
    }
    if (dto.facilityId) {
      await this.assertFacilityExists(dto.facilityId);
    }
    const data: Prisma.UserUpdateInput = {
      syncVersion: { increment: 1 },
    };
    if (dto.fullName !== undefined) data.fullName = dto.fullName.trim();
    if (dto.role !== undefined) data.role = dto.role;
    if (dto.facilityId !== undefined) {
      data.facility = dto.facilityId
        ? { connect: { id: dto.facilityId } }
        : { disconnect: true };
    }
    if (dto.phone !== undefined) data.phone = dto.phone;
    if (dto.medicalLicenseNo !== undefined) {
      data.medicalLicenseNo = dto.medicalLicenseNo;
    }
    if (dto.isActive !== undefined) data.isActive = dto.isActive;
    if (dto.password !== undefined) {
      data.passwordHash = await bcrypt.hash(dto.password, 12);
    }
    const updated = await this.prisma.user.update({
      where: { id },
      data,
      select: SAFE_USER_SELECT,
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: updated.facilityId,
      action: 'user.update',
      resource: 'user',
      resourceId: id,
      metadata: { role: updated.role },
    });
    return updated;
  }

  async remove(actor: AuthUser, id: string) {
    if (actor.id === id) {
      throw new BadRequestException('You cannot delete your own account');
    }
    const user = await this.prisma.user.findFirst({
      where: { id, deletedAt: null },
    });
    if (!user) throw new NotFoundException('User not found');
    await this.prisma.user.update({
      where: { id },
      data: { deletedAt: new Date(), isActive: false, syncVersion: { increment: 1 } },
    });
    await this.prisma.refreshToken.updateMany({
      where: { userId: id, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: user.facilityId,
      action: 'user.delete',
      resource: 'user',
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

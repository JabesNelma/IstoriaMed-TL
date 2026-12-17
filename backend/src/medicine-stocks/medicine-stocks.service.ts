import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { AuditService } from '../common/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import {
  AdjustMedicineStockDto,
  CreateMedicineStockDto,
  UpdateMedicineStockDto,
} from './dto/medicine-stock.dto';

@Injectable()
export class MedicineStocksService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  private adminFacility(actor: AuthUser, requestedFacilityId?: string) {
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
      throw new ForbiddenException('Cannot create stock in another facility');
    }
    return actor.facilityId;
  }

  async list(actor: AuthUser, facilityId?: string) {
    const scoped = this.adminFacility(actor, facilityId);
    return this.prisma.medicineStock.findMany({
      where: {
        deletedAt: null,
        ...(scoped ? { facilityId: scoped } : {}),
      },
      include: { facility: { select: { id: true, name: true, code: true } } },
      orderBy: { medicineName: 'asc' },
    });
  }

  async create(actor: AuthUser, dto: CreateMedicineStockDto) {
    const facilityId = await this.resolveCreateFacility(actor, dto.facilityId);
    const stock = await this.prisma.medicineStock.create({
      data: {
        facilityId,
        medicineName: dto.medicineName.trim(),
        quantity: dto.quantity,
        unit: dto.unit.trim(),
        minimumQuantity: dto.minimumQuantity ?? 0,
        clientId: dto.clientId ?? null,
      },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId,
      action: 'medicine_stock.create',
      resource: 'medicine_stock',
      resourceId: stock.id,
    });
    return stock;
  }

  async update(actor: AuthUser, id: string, dto: UpdateMedicineStockDto) {
    const stock = await this.getScopedStock(actor, id);
    const data: Prisma.MedicineStockUpdateInput = {
      syncVersion: { increment: 1 },
    };
    if (dto.medicineName !== undefined) data.medicineName = dto.medicineName.trim();
    if (dto.quantity !== undefined) data.quantity = dto.quantity;
    if (dto.unit !== undefined) data.unit = dto.unit.trim();
    if (dto.minimumQuantity !== undefined) {
      data.minimumQuantity = dto.minimumQuantity;
    }
    if (dto.facilityId !== undefined && actor.role === Role.SUPER_ADMIN) {
      await this.assertFacility(dto.facilityId);
      data.facility = { connect: { id: dto.facilityId } };
    }
    const updated = await this.prisma.medicineStock.update({
      where: { id },
      data,
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: updated.facilityId,
      action: 'medicine_stock.update',
      resource: 'medicine_stock',
      resourceId: id,
    });
    return updated;
  }

  async adjust(actor: AuthUser, id: string, dto: AdjustMedicineStockDto) {
    const stock = await this.getScopedStock(actor, id);
    const nextQuantity = stock.quantity + dto.delta;
    if (nextQuantity < 0) {
      throw new BadRequestException('Stock quantity cannot be negative');
    }
    const updated = await this.prisma.medicineStock.update({
      where: { id },
      data: {
        quantity: nextQuantity,
        syncVersion: { increment: 1 },
      },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: stock.facilityId,
      action: 'medicine_stock.adjust',
      resource: 'medicine_stock',
      resourceId: id,
      metadata: { delta: dto.delta },
    });
    return updated;
  }

  async remove(actor: AuthUser, id: string) {
    const stock = await this.getScopedStock(actor, id);
    await this.prisma.medicineStock.update({
      where: { id },
      data: { deletedAt: new Date(), syncVersion: { increment: 1 } },
    });
    await this.audit.log({
      actorId: actor.id,
      facilityId: stock.facilityId,
      action: 'medicine_stock.delete',
      resource: 'medicine_stock',
      resourceId: id,
    });
    return { success: true };
  }

  private async getScopedStock(actor: AuthUser, id: string) {
    const stock = await this.prisma.medicineStock.findFirst({
      where: { id, deletedAt: null },
    });
    if (!stock) throw new NotFoundException('Medicine stock not found');
    if (
      actor.role !== Role.SUPER_ADMIN &&
      stock.facilityId !== actor.facilityId
    ) {
      throw new ForbiddenException('Cannot access stock from another facility');
    }
    return stock;
  }

  private async assertFacility(facilityId: string) {
    const facility = await this.prisma.facility.findFirst({
      where: { id: facilityId, deletedAt: null },
      select: { id: true },
    });
    if (!facility) throw new BadRequestException('Facility not found');
  }
}

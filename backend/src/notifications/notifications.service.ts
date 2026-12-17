import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { AuthUser } from '../common/auth-user';
import { AuditService } from '../common/audit.service';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class NotificationsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async listMine(actor: AuthUser) {
    return this.prisma.notification.findMany({
      where: {
        deletedAt: null,
        patient: { userId: actor.id, deletedAt: null },
      },
      include: {
        prescription: {
          select: { id: true, medicineName: true, dosage: true },
        },
        medicalRecord: {
          select: { id: true, nextCheckupDate: true, facilityName: true },
        },
      },
      orderBy: { scheduledTime: 'asc' },
      take: 500,
    });
  }

  async complete(actor: AuthUser, id: string) {
    const notification = await this.prisma.notification.findFirst({
      where: { id, deletedAt: null },
      include: { patient: { select: { userId: true } } },
    });
    if (!notification) throw new NotFoundException('Notification not found');
    if (notification.patient.userId !== actor.id) {
      throw new ForbiddenException('Cannot modify another user notification');
    }
    const updated = await this.prisma.notification.update({
      where: { id },
      data: {
        isCompleted: true,
        completedAt: notification.completedAt ?? new Date(),
        syncVersion: { increment: 1 },
      },
    });
    await this.audit.log({
      actorId: actor.id,
      action: 'notification.complete',
      resource: 'notification',
      resourceId: id,
    });
    return updated;
  }
}

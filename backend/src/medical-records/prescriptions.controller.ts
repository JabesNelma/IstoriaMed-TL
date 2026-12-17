import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { MedicalRecordsService } from './medical-records.service';

@ApiTags('prescriptions')
@ApiBearerAuth()
@Controller('prescriptions')
export class PrescriptionsController {
  constructor(private readonly service: MedicalRecordsService) {}

  @Roles(
    Role.PATIENT,
    Role.DOCTOR,
    Role.NURSE,
    Role.MIDWIFE,
    Role.HOSPITAL_ADMIN,
    Role.SUPER_ADMIN,
  )
  @Get()
  list(
    @CurrentUser() user: AuthUser,
    @Query('patientId') patientId?: string,
    @Query('medicalRecordId') medicalRecordId?: string,
  ) {
    return this.service.listPrescriptions(user, { patientId, medicalRecordId });
  }
}

import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { CreateMedicalRecordDto } from './dto/medical-record.dto';
import { MedicalRecordsService } from './medical-records.service';

@ApiTags('medical-records')
@ApiBearerAuth()
@Controller('medical-records')
export class MedicalRecordsController {
  constructor(private readonly service: MedicalRecordsService) {}

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Get('today-consultations')
  todayConsultations(
    @CurrentUser() user: AuthUser,
    @Query('date') date?: string,
    @Query('tzOffset') tzOffset?: string,
  ) {
    return this.service.todayConsultations(user, date, tzOffset);
  }

  @Roles(Role.DOCTOR, Role.NURSE, Role.MIDWIFE)
  @Post()
  @ApiOperation({
    operationId: 'createMedicalRecord',
    summary:
      'Append-only medical record creation (audit metadata is taken from the authenticated examiner)',
  })
  create(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateMedicalRecordDto,
  ) {
    return this.service.create(user, dto);
  }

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
    @Query('facilityId') facilityId?: string,
  ) {
    return this.service.list(user, { patientId, facilityId });
  }

  @Roles(
    Role.PATIENT,
    Role.DOCTOR,
    Role.NURSE,
    Role.MIDWIFE,
    Role.HOSPITAL_ADMIN,
    Role.SUPER_ADMIN,
  )
  @Get(':id')
  findOne(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.findOne(user, id);
  }
}

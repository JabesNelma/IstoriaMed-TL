import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { AuthUser } from '../common/auth-user';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import {
  CreatePatientDto,
  PatientListQueryDto,
  UpdatePatientDto,
} from './dto/patient.dto';
import { PatientsService } from './patients.service';

@ApiTags('patients')
@ApiBearerAuth()
@Controller('patients')
export class PatientsController {
  constructor(private readonly patientsService: PatientsService) {}

  @Roles(Role.PATIENT)
  @Get('me')
  me(@CurrentUser() user: AuthUser) {
    return this.patientsService.me(user);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Get('stats')
  stats(
    @CurrentUser() user: AuthUser,
    @Query('facilityId') facilityId?: string,
  ) {
    return this.patientsService.stats(user, facilityId);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Get('today-consultations')
  todayConsultations(
    @CurrentUser() user: AuthUser,
    @Query('date') date?: string,
    @Query('tzOffset') tzOffset?: string,
  ) {
    return this.patientsService.todayConsultations(user, date, tzOffset);
  }

  @Roles(
    Role.HOSPITAL_ADMIN,
    Role.SUPER_ADMIN,
    Role.DOCTOR,
    Role.NURSE,
    Role.MIDWIFE,
  )
  @Get()
  list(
    @CurrentUser() user: AuthUser,
    @Query() query: PatientListQueryDto,
  ) {
    return this.patientsService.list(user, query);
  }

  @Roles(
    Role.HOSPITAL_ADMIN,
    Role.SUPER_ADMIN,
    Role.DOCTOR,
    Role.NURSE,
    Role.MIDWIFE,
    Role.PATIENT,
  )
  @Get(':id')
  findOne(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.patientsService.findOne(user, id);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Post()
  create(@CurrentUser() user: AuthUser, @Body() dto: CreatePatientDto) {
    return this.patientsService.create(user, dto);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Patch(':id')
  update(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdatePatientDto,
  ) {
    return this.patientsService.update(user, id, dto);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Delete(':id')
  remove(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.patientsService.remove(user, id);
  }
}

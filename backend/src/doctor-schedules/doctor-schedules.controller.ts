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
  CreateDoctorScheduleDto,
  UpdateDoctorScheduleDto,
} from './dto/doctor-schedule.dto';
import { DoctorSchedulesService } from './doctor-schedules.service';

@ApiTags('doctor-schedules')
@ApiBearerAuth()
@Controller('doctor-schedules')
export class DoctorSchedulesController {
  constructor(private readonly service: DoctorSchedulesService) {}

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
    @Query('date') date?: string,
    @Query('fromTime') fromTime?: string,
    @Query('toTime') toTime?: string,
    @Query('isPresent') isPresent?: string,
    @Query('doctorId') doctorId?: string,
    @Query('facilityId') facilityId?: string,
  ) {
    return this.service.list(user, {
      date,
      fromTime,
      toTime,
      isPresent,
      doctorId,
      facilityId,
    });
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Post()
  create(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateDoctorScheduleDto,
  ) {
    return this.service.create(user, dto);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Patch(':id')
  update(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateDoctorScheduleDto,
  ) {
    return this.service.update(user, id, dto);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Delete(':id')
  remove(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.remove(user, id);
  }
}

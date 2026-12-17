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
  AdjustMedicineStockDto,
  CreateMedicineStockDto,
  UpdateMedicineStockDto,
} from './dto/medicine-stock.dto';
import { MedicineStocksService } from './medicine-stocks.service';

@ApiTags('medicine-stocks')
@ApiBearerAuth()
@Controller('medicine-stocks')
export class MedicineStocksController {
  constructor(private readonly service: MedicineStocksService) {}

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Get()
  list(
    @CurrentUser() user: AuthUser,
    @Query('facilityId') facilityId?: string,
  ) {
    return this.service.list(user, facilityId);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Post()
  create(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateMedicineStockDto,
  ) {
    return this.service.create(user, dto);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Patch(':id')
  update(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateMedicineStockDto,
  ) {
    return this.service.update(user, id, dto);
  }

  @Roles(Role.HOSPITAL_ADMIN, Role.SUPER_ADMIN)
  @Post(':id/adjust')
  adjust(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdjustMedicineStockDto,
  ) {
    return this.service.adjust(user, id, dto);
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

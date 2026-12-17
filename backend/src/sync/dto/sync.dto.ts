import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsEnum,
  IsIn,
  IsISO8601,
  IsNotEmpty,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  ValidateNested,
} from 'class-validator';

export enum SyncResource {
  PATIENTS = 'patients',
  MEDICAL_RECORDS = 'medical_records',
  PRESCRIPTIONS = 'prescriptions',
  NOTIFICATIONS = 'notifications',
  MEDICINE_STOCKS = 'medicine_stocks',
  DOCTOR_SCHEDULES = 'doctor_schedules',
  USERS = 'users',
}

export class SyncPullDto {
  @ApiPropertyOptional({ enum: SyncResource })
  @IsOptional()
  @IsEnum(SyncResource)
  resource?: SyncResource;

  @ApiPropertyOptional({ example: '2026-12-17T00:00:00.000Z' })
  @IsOptional()
  @IsISO8601()
  since?: string;

  @ApiPropertyOptional({ description: 'SUPER_ADMIN facility filter' })
  @IsOptional()
  @IsUUID()
  facilityId?: string;
}

export class SyncPushChangeDto {
  @ApiProperty({ enum: SyncResource })
  @IsEnum(SyncResource)
  resource: SyncResource;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  @MaxLength(120)
  clientId: string;

  @ApiPropertyOptional({ enum: ['upsert', 'delete'], default: 'upsert' })
  @IsOptional()
  @IsIn(['upsert', 'delete'])
  operation?: 'upsert' | 'delete';

  @ApiPropertyOptional({ type: Object })
  @IsOptional()
  @IsObject()
  data?: Record<string, unknown>;

  @ApiPropertyOptional({ example: '2026-12-17T08:00:00.000Z' })
  @IsOptional()
  @IsISO8601()
  updatedAt?: string;

  @ApiPropertyOptional({ description: 'Server id for rows created without a clientId' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  serverId?: string;
}

export class SyncPushDto {
  @ApiProperty({ type: [SyncPushChangeDto] })
  @IsArray()
  @ArrayMaxSize(100)
  @ValidateNested({ each: true })
  @Type(() => SyncPushChangeDto)
  changes: SyncPushChangeDto[];
}

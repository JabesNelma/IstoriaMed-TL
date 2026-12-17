import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import {
  IsBoolean,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  MaxLength,
} from 'class-validator';

const TIME_PATTERN = /^([01]\d|2[0-3]):[0-5]\d$/;

export class CreateDoctorScheduleDto {
  @ApiProperty()
  @IsUUID()
  doctorId: string;

  @ApiProperty({ example: '2026-12-17' })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  scheduleDate: string;

  @ApiProperty({ example: '08:00' })
  @Matches(TIME_PATTERN)
  startTime: string;

  @ApiProperty({ example: '16:00' })
  @Matches(TIME_PATTERN)
  endTime: string;

  @ApiPropertyOptional({ default: false })
  @IsOptional()
  @IsBoolean()
  isPresent?: boolean;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  facilityId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(120)
  clientId?: string;
}

export class UpdateDoctorScheduleDto extends PartialType(CreateDoctorScheduleDto) {}

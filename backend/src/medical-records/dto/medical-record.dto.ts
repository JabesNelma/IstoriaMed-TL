import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsPositive,
  IsString,
  IsUUID,
  Matches,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';

export class PrescriptionItemDto {
  @ApiProperty({ example: 'Paracetamol 500mg' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  medicineName: string;

  @ApiProperty({ example: '1 tablet bila demam' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  dosage: string;

  @ApiProperty({ example: 3 })
  @IsInt()
  @Min(1)
  frequencyPerDay: number;

  @ApiProperty({ example: 5 })
  @IsInt()
  @Min(1)
  durationDays: number;

  @ApiPropertyOptional({ example: ['07:00', '13:00', '19:00'] })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(24)
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/, {
    each: true,
    message: 'reminderTimes entries must use HH:mm format',
  })
  reminderTimes?: string[];

  @ApiPropertyOptional({ example: '2026-12-17' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  startDate?: string;
}

export class CreateMedicalRecordDto {
  @ApiProperty()
  @IsUUID()
  patientId: string;

  @ApiProperty({ example: 'Demam 3 hari' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(5000)
  subjective: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsInt()
  @Min(1)
  bloodPressureSystolic?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsInt()
  @Min(1)
  bloodPressureDiastolic?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  @IsPositive()
  temperature?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  @IsPositive()
  weight?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsInt()
  @Min(1)
  pulse?: number;

  @ApiPropertyOptional({ description: 'Doctor only; forbidden for nurse/midwife' })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  assessmentDiagnosis?: string;

  @ApiPropertyOptional({ description: 'Doctor only; forbidden for nurse/midwife' })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  treatmentPlan?: string;

  @ApiPropertyOptional({ example: '2026-12-24' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  nextCheckupDate?: string;

  @ApiPropertyOptional({ type: [PrescriptionItemDto], description: 'Doctor only' })
  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => PrescriptionItemDto)
  prescriptions?: PrescriptionItemDto[];

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(120)
  clientId?: string;
}

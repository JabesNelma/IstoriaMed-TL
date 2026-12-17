import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import {
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  Min,
  NotEquals,
} from 'class-validator';

export class CreateMedicineStockDto {
  @ApiProperty({ example: 'Paracetamol 500mg' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  medicineName: string;

  @ApiProperty({ example: 100 })
  @IsInt()
  @Min(0)
  quantity: number;

  @ApiProperty({ example: 'tablet' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(40)
  unit: string;

  @ApiPropertyOptional({ example: 20 })
  @IsOptional()
  @IsInt()
  @Min(0)
  minimumQuantity?: number;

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

export class UpdateMedicineStockDto extends PartialType(CreateMedicineStockDto) {}

export class AdjustMedicineStockDto {
  @ApiProperty({ example: -5, description: 'Positive adds stock, negative subtracts' })
  @IsInt()
  @NotEquals(0)
  delta: number;
}

import { ApiProperty } from '@nestjs/swagger';
import { IsEnum, IsInt, IsNumber, IsString, Max, Min } from 'class-validator';
import { FarmType, TriggerType } from '@prisma/client';

export class CreateProductDto {
  @ApiProperty({ example: 'Basic Crop Cover - Copperbelt' })
  @IsString()
  name: string;

  @ApiProperty({ enum: FarmType })
  @IsEnum(FarmType)
  farmType: FarmType;

  @ApiProperty({ enum: TriggerType, example: TriggerType.DROUGHT })
  @IsEnum(TriggerType)
  triggerType: TriggerType;

  @ApiProperty({ example: 'Copperbelt' })
  @IsString()
  district: string;

  @ApiProperty({ example: 60, description: 'Rainfall (mm) below which a DROUGHT trigger fires' })
  @IsNumber()
  rainfallMinMm: number;

  @ApiProperty({ example: 250, description: 'Rainfall (mm) above which a FLOOD trigger fires' })
  @IsNumber()
  rainfallMaxMm: number;

  @ApiProperty({ example: 500 })
  @IsNumber()
  coverageAmount: number;

  @ApiProperty({ example: 50 })
  @IsNumber()
  premiumAmount: number;

  @ApiProperty({ example: 11, description: 'Month (1-12) the monitored rainfall season starts' })
  @IsInt()
  @Min(1)
  @Max(12)
  seasonStartMonth: number;

  @ApiProperty({ example: 4, description: 'Month (1-12) the monitored rainfall season ends' })
  @IsInt()
  @Min(1)
  @Max(12)
  seasonEndMonth: number;
}

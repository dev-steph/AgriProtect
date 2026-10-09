import { ApiProperty } from '@nestjs/swagger';
import { IsEnum, IsNumber, IsOptional, IsString } from 'class-validator';
import { FarmType } from '@prisma/client';

export class UpdateFarmerProfileDto {
  @ApiProperty({ enum: FarmType, required: false })
  @IsOptional()
  @IsEnum(FarmType)
  farmType?: FarmType;

  @ApiProperty({ required: false, example: 'Maize' })
  @IsOptional()
  @IsString()
  cropType?: string;

  @ApiProperty({ required: false, example: 'Cattle' })
  @IsOptional()
  @IsString()
  livestockType?: string;

  @ApiProperty({ required: false, example: 2.5 })
  @IsOptional()
  @IsNumber()
  farmSizeHectares?: number;

  @ApiProperty({ required: false, example: '+260977123456' })
  @IsOptional()
  @IsString()
  mobileMoneyNumber?: string;

  @ApiProperty({ required: false, example: 'BEM', enum: ['EN', 'BEM', 'NYA'] })
  @IsOptional()
  @IsString()
  preferredLanguage?: string;
}

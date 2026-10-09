import { ApiProperty } from '@nestjs/swagger';
import { IsEnum, IsNotEmpty, IsOptional, IsString, MinLength } from 'class-validator';
import { Role } from '../../common/enums/role.enum';

export class RegisterDto {
  @ApiProperty({ example: '+260977123456' })
  @IsString()
  @IsNotEmpty()
  phoneNumber: string;

  @ApiProperty({ example: 'StrongPass123' })
  @IsString()
  @MinLength(6)
  password: string;

  @ApiProperty({ enum: Role, example: Role.FARMER })
  @IsEnum(Role)
  role: Role;

  // Farmer-specific fields - required only when role = FARMER.
  // Validated at the service layer since they're conditional on role.
  @ApiProperty({ required: false, example: 'Chanda Mwansa' })
  @IsOptional()
  @IsString()
  fullName?: string;

  @ApiProperty({ required: false, example: '123456/78/9' })
  @IsOptional()
  @IsString()
  nrcNumber?: string;

  @ApiProperty({ required: false, example: 'Mpongwe' })
  @IsOptional()
  @IsString()
  district?: string;
}

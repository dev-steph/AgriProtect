import { ApiProperty } from '@nestjs/swagger';
import { IsString } from 'class-validator';

export class CreatePolicyDto {
  @ApiProperty({ example: 'a3f1c2e4-...-product-id' })
  @IsString()
  productId: string;
}

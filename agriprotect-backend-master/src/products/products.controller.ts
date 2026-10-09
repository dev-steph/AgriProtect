import { Body, Controller, Get, Param, Patch, Post, Query, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '../common/enums/role.enum';
import { ProductsService } from './products.service';
import { CreateProductDto } from './dto/create-product.dto';

@ApiTags('products')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('products')
export class ProductsController {
  constructor(private productsService: ProductsService) {}

  @Post()
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  create(@Body() dto: CreateProductDto, @Req() req: any) {
    return this.productsService.create(dto, req.user.userId);
  }

  // Open to any authenticated role - farmers need this to see what they can buy
  @Get()
  findActive(@Query('district') district?: string, @Query('farmType') farmType?: string) {
    return this.productsService.findActive({ district, farmType });
  }

  @Get('meta')
  getMeta() {
    return {
      cropTypes: ['Maize', 'Wheat', 'Soybeans', 'Cassava', 'Sorghum', 'Sunflower'],
      livestockTypes: ['Cattle', 'Poultry', 'Pigs', 'Goats', 'Sheep'],
      districts: [
        'Copperbelt',
        'Lusaka',
        'Central',
        'Eastern',
        'Northern',
        'Southern',
        'Western',
        'Luapula',
        'Muchinga',
        'North-Western',
      ],
    };
  }

  @Get(':id')
  findById(@Param('id') id: string) {
    return this.productsService.findById(id);
  }

  @Patch(':id/suspend')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  suspend(@Param('id') id: string, @Req() req: any) {
    return this.productsService.suspend(id, req.user.userId);
  }
}

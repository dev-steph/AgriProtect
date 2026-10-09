import { Body, Controller, Get, Param, Patch, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '../common/enums/role.enum';
import { FarmersService } from './farmers.service';
import { UpdateFarmerProfileDto } from './dto/update-farmer-profile.dto';

@ApiTags('farmers')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('farmers')
export class FarmersController {
  constructor(private farmersService: FarmersService) {}

  @Get('me/dashboard')
  @Roles(Role.FARMER)
  getDashboard(@Req() req: any) {
    return this.farmersService.getDashboard(req.user.userId);
  }

  @Get('me')
  @Roles(Role.FARMER)
  getMyProfile(@Req() req: any) {
    return this.farmersService.findByUserId(req.user.userId);
  }

  @Patch('me')
  @Roles(Role.FARMER)
  updateMyProfile(@Req() req: any, @Body() dto: UpdateFarmerProfileDto) {
    return this.farmersService.updateProfile(req.user.userId, dto);
  }

  @Get()
  @Roles(Role.COOP_ADMIN, Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  search(
    @Req() req: any,
  ) {
    return this.farmersService.searchFarmers({
      search: req.query.search,
      district: req.query.district,
      page: req.query.page,
      limit: req.query.limit,
    });
  }


  @Get(':id')
  @Roles(Role.COOP_ADMIN, Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  getById(@Param('id') id: string) {
    return this.farmersService.findById(id);
  }

  @Get('district/:district')
  @Roles(Role.COOP_ADMIN, Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  listByDistrict(@Param('district') district: string) {
    return this.farmersService.listByDistrict(district);
  }
}

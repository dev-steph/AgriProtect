import { Body, Controller, Get, Param, Patch, Post, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '../common/enums/role.enum';
import { PoliciesService } from './policies.service';
import { FarmersService } from '../farmers/farmers.service';
import { CreatePolicyDto } from './dto/create-policy.dto';

@ApiTags('policies')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('policies')
export class PoliciesController {
  constructor(
    private policiesService: PoliciesService,
    private farmersService: FarmersService,
  ) {}

  @Post()
  @Roles(Role.FARMER)
  create(@Body() dto: CreatePolicyDto, @Req() req: any) {
    return this.policiesService.create(dto, req.user.userId);
  }

  // TEMPORARY: stands in for the mobile money payment webhook until that
  // integration exists. Remove client-facing access to this once a real
  // payment provider confirms transactions server-to-server instead.
  @Patch(':id/confirm-payment')
  @Roles(Role.FARMER)
  confirmPayment(@Param('id') id: string, @Req() req: any) {
    return this.policiesService.confirmPayment(id, req.user.userId);
  }

  @Get('me')
  @Roles(Role.FARMER)
  async myPolicies(@Req() req: any) {
    const farmer = await this.farmersService.findByUserId(req.user.userId);
    return this.policiesService.findByFarmer(farmer.id);
  }

  @Get(':id')
  @Roles(Role.FARMER, Role.COOP_ADMIN, Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  findById(@Param('id') id: string) {
    return this.policiesService.findById(id);
  }

  @Get('district/:district')
  @Roles(Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  findActiveByDistrict(@Param('district') district: string) {
    return this.policiesService.findActiveByDistrict(district);
  }
}

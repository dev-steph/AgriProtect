import { Body, Controller, Get, Param, Patch, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '../common/enums/role.enum';
import { PayoutsService } from './payouts.service';
import { FarmersService } from '../farmers/farmers.service';

@ApiTags('payouts')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('payouts')
export class PayoutsController {
  constructor(
    private payoutsService: PayoutsService,
    private farmersService: FarmersService,
  ) {}

  @Get('me')
  @Roles(Role.FARMER)
  async myPayouts(@Req() req: any) {
    const farmer = await this.farmersService.findByUserId(req.user.userId);
    return this.payoutsService.findByFarmer(farmer.id);
  }

  @Get('policy/:policyId')
  @Roles(Role.FARMER, Role.COOP_ADMIN, Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  findByPolicy(@Param('policyId') policyId: string) {
    return this.payoutsService.findByPolicy(policyId);
  }

  @Get('pending')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  findPending() {
    return this.payoutsService.findPending();
  }

  @Patch(':id/processing')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  markProcessing(@Param('id') id: string, @Req() req: any) {
    return this.payoutsService.markProcessing(id, req.user.userId);
  }

  @Patch(':id/paid')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  markPaid(@Param('id') id: string, @Body() body: { providerRef?: string }, @Req() req: any) {
    return this.payoutsService.markPaid(
      id,
      body?.providerRef || `TXN-${Date.now()}`,
      req.user.userId,
    );
  }

  @Patch(':id/failed')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  markFailed(@Param('id') id: string, @Body() body: { reason?: string }, @Req() req: any) {
    return this.payoutsService.markFailed(
      id,
      body?.reason || 'Payment failed',
      req.user.userId,
    );
  }
}


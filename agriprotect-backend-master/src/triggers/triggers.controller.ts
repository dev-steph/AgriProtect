import { Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '../common/enums/role.enum';
import { TriggersService } from './triggers.service';
import { WeatherService } from '../weather/weather.service';
import { PrismaService } from '../prisma/prisma.service';

@ApiTags('triggers')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('triggers')
export class TriggersController {
  constructor(
    private triggersService: TriggersService,
    private weatherService: WeatherService,
    private prisma: PrismaService,
  ) {}

  /**
   * Manual trigger-run for a district - lets you test the full pipeline
   * (ingest weather -> evaluate policies -> create payouts) without waiting
   * for the daily cron job. Useful in dev and for the insurer admin to
   * force a re-check if needed. Pulls a fresh mock reading each call.
   */
  @Post(':district/run')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  async runForDistrict(@Param('district') district: string) {
    await this.weatherService.ingestLatest(district);
    return this.triggersService.evaluateDistrict(district);
  }

  @Get('policy/:policyId')
  @Roles(Role.FARMER, Role.COOP_ADMIN, Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  getEventsForPolicy(@Param('policyId') policyId: string) {
    return this.prisma.triggerEvent.findMany({
      where: { policyId },
      orderBy: { evaluatedAt: 'desc' },
    });
  }

  @Get('district/:district/active')
  @Roles(Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  getActiveEventsForDistrict(@Param('district') district: string) {
    return this.prisma.triggerEvent.findMany({
      where: { status: 'TRIGGERED', policy: { product: { district } } },
      include: { policy: { include: { farmer: true } } },
      orderBy: { evaluatedAt: 'desc' },
    });
  }
}

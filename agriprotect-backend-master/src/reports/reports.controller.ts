import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '../common/enums/role.enum';
import { ReportsService } from './reports.service';

@ApiTags('reports')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('reports')
export class ReportsController {
  constructor(private reportsService: ReportsService) {}

  @Get('risk-exposure')
  @Roles(Role.INSURER_ADMIN, Role.PIA_AUDITOR, Role.SUPER_ADMIN)
  getRiskExposure() {
    return this.reportsService.getRiskExposure();
  }

  @Get('admin-summary')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  getAdminSummary() {
    return this.reportsService.getAdminSummary();
  }
}

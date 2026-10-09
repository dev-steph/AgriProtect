import { Body, Controller, Get, Param, Post, Put, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '../common/enums/role.enum';
import { SettingsService } from './settings.service';

@ApiTags('settings')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('settings')
export class SettingsController {
  constructor(private settingsService: SettingsService) {}

  @Get()
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  getAll() {
    return this.settingsService.getAll();
  }

  @Put(':key')
  @Roles(Role.SUPER_ADMIN)
  upsert(
    @Param('key') key: string,
    @Body() body: { value: string; provider?: string; isActive?: boolean },
  ) {
    return this.settingsService.upsert(key, body);
  }

  @Post(':key/test-connection')
  @Roles(Role.INSURER_ADMIN, Role.SUPER_ADMIN)
  testConnection(@Param('key') key: string) {
    return this.settingsService.testConnection(key);
  }
}

import { Controller, Get, Param, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { WeatherService } from './weather.service';

@ApiTags('weather-alerts')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('weather-alerts')
export class WeatherAlertsController {
  constructor(private weatherService: WeatherService) {}

  @Get(':district')
  getAlerts(@Param('district') district: string) {
    return this.weatherService.getAlerts(district);
  }
}

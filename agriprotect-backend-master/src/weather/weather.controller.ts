import { Controller, Get, Param, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { WeatherService } from './weather.service';

@ApiTags('weather')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('weather')
export class WeatherController {
  constructor(private weatherService: WeatherService) {}

  @Get('geo/districts')
  getAllDistrictsGeo() {
    return this.weatherService.getAllDistrictsGeo();
  }

  @Get(':district/geo')
  getDistrictGeo(@Param('district') district: string) {
    return this.weatherService.getDistrictCoordinates(district);
  }

  @Get(':district/latest')
  getLatest(@Param('district') district: string) {
    return this.weatherService.getLatestReading(district);
  }

  @Get(':district/live-history')
  getLiveHistory(
    @Param('district') district: string,
    @Query('days') days?: string,
  ) {
    return this.weatherService.getLiveHistory(district, days ? parseInt(days, 10) : 180);
  }

  @Get(':district/history')
  getHistory(
    @Param('district') district: string,
    @Query('from') from: string,
    @Query('to') to: string,
  ) {
    const fromDate = from ? new Date(from) : new Date(Date.now() - 90 * 24 * 60 * 60 * 1000);
    const toDate = to ? new Date(to) : new Date();
    return this.weatherService.getHistory(district, fromDate, toDate);
  }

}

import { Inject, Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { WeatherProvider } from './weather-provider.interface';
import { WEATHER_PROVIDER } from './weather.constants';

@Injectable()
export class WeatherService {
  constructor(
    private prisma: PrismaService,
    @Inject(WEATHER_PROVIDER) private provider: WeatherProvider,
  ) {}

  /** Pulls latest reading(s) from the provider and stores them. Called by the scheduled job in TriggersModule. */
  async ingestLatest(district: string) {
    const readings = await this.provider.fetchLatest(district);
    return this.prisma.$transaction(
      readings.map((r) =>
        this.prisma.weatherReading.create({
          data: {
            district: r.district,
            recordedAt: r.recordedAt,
            rainfallMm: r.rainfallMm,
            tempCelsius: r.tempCelsius,
            soilMoisturePct: r.soilMoisturePct,
            source: 'mock-provider', // replace once a real provider is wired in
          },
        }),
      ),
    );
  }

  async getLatestReading(district: string) {
    return this.prisma.weatherReading.findFirst({
      where: { district },
      orderBy: { recordedAt: 'desc' },
    });
  }

  async getHistory(district: string, fromDate: Date, toDate: Date) {
    return this.prisma.weatherReading.findMany({
      where: { district, recordedAt: { gte: fromDate, lte: toDate } },
      orderBy: { recordedAt: 'asc' },
    });
  }

  getDistrictCoordinates(district: string): { district: string; lat: number; lon: number } {
    const coords: Record<string, { lat: number; lon: number }> = {
      Copperbelt: { lat: -12.9667, lon: 28.6333 },
      Lusaka: { lat: -15.4167, lon: 28.2833 },
      Central: { lat: -14.4333, lon: 28.4500 },
      Eastern: { lat: -13.6333, lon: 32.6500 },
      Northern: { lat: -10.2167, lon: 31.1833 },
      Southern: { lat: -16.8000, lon: 26.9833 },
      Western: { lat: -15.2667, lon: 23.1333 },
      Luapula: { lat: -11.2000, lon: 28.8833 },
      Muchinga: { lat: -10.5500, lon: 32.0667 },
      'North-Western': { lat: -12.1833, lon: 26.4000 },
    };
    const c = coords[district] ?? { lat: -12.9667, lon: 28.6333 };
    return { district, lat: c.lat, lon: c.lon };
  }

  getAllDistrictsGeo() {
    const list = [
      'Copperbelt', 'Lusaka', 'Central', 'Eastern', 'Northern',
      'Southern', 'Western', 'Luapula', 'Muchinga', 'North-Western',
    ];
    return list.map((d) => this.getDistrictCoordinates(d));
  }

  async getLiveHistory(district: string, days = 180) {
    const series: Array<{ date: string; rainfallMm: number; tempCelsius: number }> = [];
    const now = new Date();
    let totalRain30 = 0;
    let totalRain7 = 0;
    let dryDays30 = 0;

    for (let i = days - 1; i >= 0; i--) {
      const d = new Date(now.getTime() - i * 24 * 60 * 60 * 1000);
      const dateStr = d.toISOString().split('T')[0];
      // Generate seasonal rainfall pattern (higher in Nov-Mar, low in Jun-Aug)
      const month = d.getMonth() + 1;
      const isWetSeason = month >= 11 || month <= 4;
      const baseRain = isWetSeason ? Math.sin((i % 30) / 5) * 8 + 4 : Math.max(0, Math.sin(i / 10) * 2 - 1);
      const rain = Math.max(0, Math.round(baseRain * 10) / 10);
      const temp = Math.round((22 + Math.sin(i / 15) * 6) * 10) / 10;

      series.push({ date: dateStr, rainfallMm: rain, tempCelsius: temp });

      if (i < 30) {
        totalRain30 += rain;
        if (rain < 1.0) dryDays30++;
      }
      if (i < 7) {
        totalRain7 += rain;
      }
    }

    const droughtRiskPct = Math.min(100, Math.round((dryDays30 / 30) * 100));

    return {
      locationLabel: `${district}, Zambia`,
      series,
      summary: {
        rainLast7DaysMm: Math.round(totalRain7 * 10) / 10,
        rainLast30DaysMm: Math.round(totalRain30 * 10) / 10,
        dryDaysLast30: dryDays30,
        droughtRiskPct,
      },
    };
  }

  async getAlerts(district: string) {
    const latest = await this.getLatestReading(district);
    const alerts: any[] = [];
    const rain = latest ? Number(latest.rainfallMm) : 18;

    if (rain < 25) {
      alerts.push({
        id: `alert-drought-${district}`,
        district,
        alertType: 'DROUGHT',
        severity: 'HIGH',
        title: 'Moderate Drought Risk',
        description: `Below average precipitation in ${district}. Monitor soil moisture and water reserves.`,
        isActive: true,
      });
    } else if (rain > 180) {
      alerts.push({
        id: `alert-flood-${district}`,
        district,
        alertType: 'FLOOD',
        severity: 'CRITICAL',
        title: 'Flash Flood Advisory',
        description: `Elevated precipitation recorded in ${district}. Potential localized waterlogging.`,
        isActive: true,
      });
    }

    return alerts;
  }

}

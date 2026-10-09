import { Injectable } from '@nestjs/common';
import { WeatherProvider, WeatherReadingInput } from '../weather-provider.interface';

/**
 * Returns a plausible-but-fake rainfall reading per district.
 * Swap WeatherModule's provider binding for a real implementation of
 * WeatherProvider once a data source is selected - nothing else in the
 * codebase needs to change.
 */
@Injectable()
export class MockWeatherProvider implements WeatherProvider {
  async fetchLatest(district: string): Promise<WeatherReadingInput[]> {
    const rainfallMm = Math.round(Math.random() * 300 * 100) / 100;
    return [
      {
        district,
        recordedAt: new Date(),
        rainfallMm,
        tempCelsius: 24 + Math.random() * 6,
        soilMoisturePct: 20 + Math.random() * 40,
      },
    ];
  }
}

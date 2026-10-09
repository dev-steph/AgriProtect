import { Module } from '@nestjs/common';
import { WeatherService } from './weather.service';
import { WeatherController } from './weather.controller';
import { MockWeatherProvider } from './providers/mock-weather.provider';
import { WEATHER_PROVIDER } from './weather.constants';

import { WeatherAlertsController } from './weather-alerts.controller';

@Module({
  controllers: [WeatherController, WeatherAlertsController],
  providers: [
    WeatherService,
    {
      provide: WEATHER_PROVIDER,
      // Swap this for a real provider class once a data source is chosen -
      // everything else (service, triggers) depends only on the interface.
      useClass: MockWeatherProvider,
    },
  ],
  exports: [WeatherService],
})
export class WeatherModule {}

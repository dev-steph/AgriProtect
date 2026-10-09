import { Module } from '@nestjs/common';
import { TriggersService } from './triggers.service';
import { TriggersController } from './triggers.controller';
import { TriggerEvaluationJob } from './trigger-evaluation.job';
import { WeatherModule } from '../weather/weather.module';

@Module({
  imports: [WeatherModule],
  controllers: [TriggersController],
  providers: [TriggersService, TriggerEvaluationJob],
  exports: [TriggersService],
})
export class TriggersModule {}

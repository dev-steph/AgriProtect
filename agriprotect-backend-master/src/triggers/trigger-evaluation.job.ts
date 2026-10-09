import { Injectable, Logger } from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { PrismaService } from '../prisma/prisma.service';
import { WeatherService } from '../weather/weather.service';
import { TriggersService } from './triggers.service';

@Injectable()
export class TriggerEvaluationJob {
  private readonly logger = new Logger(TriggerEvaluationJob.name);

  constructor(
    private prisma: PrismaService,
    private weather: WeatherService,
    private triggers: TriggersService,
  ) {}

  // Once daily is enough for rainfall data; tighten this once you know how
  // often your weather source actually updates.
  @Cron(CronExpression.EVERY_DAY_AT_6AM)
  async run() {
    const districts = await this.prisma.insuranceProduct.findMany({
      where: { isActive: true },
      distinct: ['district'],
      select: { district: true },
    });

    this.logger.log(`Running trigger evaluation for ${districts.length} district(s)`);

    for (const { district } of districts) {
      try {
        await this.weather.ingestLatest(district);
        const result = await this.triggers.evaluateDistrict(district);
        this.logger.log(`${district}: evaluated ${result.evaluated} policies, ${result.triggered} triggered`);
      } catch (err) {
        this.logger.error(`Failed evaluating ${district}: ${err}`);
      }
    }
  }
}

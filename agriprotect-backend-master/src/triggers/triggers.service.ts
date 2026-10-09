import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { WeatherService } from '../weather/weather.service';
import { evaluateTrigger } from './trigger-evaluation';

@Injectable()
export class TriggersService {
  private readonly logger = new Logger(TriggersService.name);

  constructor(
    private prisma: PrismaService,
    private weather: WeatherService,
    private audit: AuditService,
  ) {}

  /**
   * Evaluates every ACTIVE policy in a district against the latest rainfall
   * reading for that district. Creates a TriggerEvent + a PENDING Payout
   * row when a threshold is breached.
   *
   * Idempotency: a policy that already has a TRIGGERED/RESOLVED TriggerEvent
   * for its current term is skipped, so re-running this (e.g. the scheduled
   * job firing twice) never double-fires a payout for the same season.
   */
  async evaluateDistrict(district: string) {
    const reading = await this.weather.getLatestReading(district);
    if (!reading) {
      this.logger.warn(`No weather reading available for ${district}, skipping evaluation`);
      return { evaluated: 0, triggered: 0 };
    }

    const activePolicies = await this.prisma.policy.findMany({
      where: { status: 'ACTIVE', product: { district } },
      include: { product: true, triggerEvents: true },
    });

    let triggeredCount = 0;

    for (const policy of activePolicies) {
      const alreadyTriggered = policy.triggerEvents.some(
        (e) => e.status === 'TRIGGERED' || e.status === 'RESOLVED',
      );
      if (alreadyTriggered) {
        continue;
      }

      const evaluation = evaluateTrigger({
        rainfallMm: Number(reading.rainfallMm),
        rainfallMinMm: Number(policy.product.rainfallMinMm),
        rainfallMaxMm: Number(policy.product.rainfallMaxMm),
        coverageAmount: Number(policy.coverageAmount),
      });

      if (!evaluation.fired) {
        continue;
      }

      await this.prisma.$transaction(async (tx) => {
        const triggerEvent = await tx.triggerEvent.create({
          data: {
            policyId: policy.id,
            triggerType: evaluation.triggerType,
            status: 'TRIGGERED',
            rainfallMm: reading.rainfallMm,
          },
        });

        await tx.payout.create({
          data: {
            policyId: policy.id,
            triggerEventId: triggerEvent.id,
            amount: evaluation.payoutAmount,
            status: 'PENDING', // actual disbursement happens once a payment gateway is wired in
          },
        });

        await this.audit.log({
          action: 'TRIGGER_FIRED',
          entityType: 'Policy',
          entityId: policy.id,
          metadata: {
            triggerType: evaluation.triggerType,
            rainfallMm: Number(reading.rainfallMm),
            payoutAmount: evaluation.payoutAmount,
          },
        });
      });

      triggeredCount += 1;
    }

    return { evaluated: activePolicies.length, triggered: triggeredCount };
  }
}

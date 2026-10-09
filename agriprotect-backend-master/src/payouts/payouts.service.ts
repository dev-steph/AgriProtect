import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';

@Injectable()
export class PayoutsService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async findByPolicy(policyId: string) {
    return this.prisma.payout.findMany({
      where: { policyId },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findByFarmer(farmerId: string) {
    return this.prisma.payout.findMany({
      where: { policy: { farmerId } },
      include: { policy: { include: { product: true } } },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findPending() {
    return this.prisma.payout.findMany({
      where: { status: 'PENDING' },
      include: { policy: { include: { farmer: true, product: true } } },
      orderBy: { createdAt: 'asc' },
    });
  }

  /**
   * STUB - call this once a mobile money gateway integration exists,
   * from the code that actually initiates a disbursement. Left here so
   * the call site is obvious to whoever builds that module next.
   */
  async markProcessing(payoutId: string, actingUserId?: string) {
    const payout = await this.getOrThrow(payoutId);
    const updated = await this.prisma.payout.update({
      where: { id: payout.id },
      data: { status: 'PROCESSING' },
    });
    await this.audit.log({
      userId: actingUserId,
      action: 'PAYOUT_PROCESSING',
      entityType: 'Payout',
      entityId: payout.id,
    });
    return updated;
  }

  async markPaid(payoutId: string, providerRef: string, actingUserId?: string) {
    const payout = await this.getOrThrow(payoutId);
    const updated = await this.prisma.payout.update({
      where: { id: payout.id },
      data: { status: 'PAID', providerRef },
    });
    await this.audit.log({
      userId: actingUserId,
      action: 'PAYOUT_PAID',
      entityType: 'Payout',
      entityId: payout.id,
      metadata: { providerRef },
    });
    return updated;
  }

  async markFailed(payoutId: string, reason: string, actingUserId?: string) {
    const payout = await this.getOrThrow(payoutId);
    const updated = await this.prisma.payout.update({
      where: { id: payout.id },
      data: { status: 'FAILED', failureReason: reason },
    });
    await this.audit.log({
      userId: actingUserId,
      action: 'PAYOUT_FAILED',
      entityType: 'Payout',
      entityId: payout.id,
      metadata: { reason },
    });
    return updated;
  }

  private async getOrThrow(id: string) {
    const payout = await this.prisma.payout.findUnique({ where: { id } });
    if (!payout) {
      throw new NotFoundException('Payout not found');
    }
    return payout;
  }
}

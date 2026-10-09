import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { CreatePolicyDto } from './dto/create-policy.dto';

@Injectable()
export class PoliciesService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  /**
   * Creates a policy in PENDING_PAYMENT state. Activation happens once
   * premium payment is confirmed - see confirmPayment(). Real mobile money
   * integration will call confirmPayment() from a webhook later; for now
   * it's exposed as a manual endpoint to unblock frontend development.
   */
  async create(dto: CreatePolicyDto, userId: string) {
    const farmer = await this.prisma.farmer.findUnique({ where: { userId } });
    if (!farmer) {
      throw new NotFoundException('Farmer profile not found for this user');
    }

    const product = await this.prisma.insuranceProduct.findUnique({ where: { id: dto.productId } });
    if (!product || !product.isActive) {
      throw new BadRequestException('Insurance product not found or no longer available');
    }

    const policy = await this.prisma.policy.create({
      data: {
        policyNumber: this.generatePolicyNumber(),
        farmerId: farmer.id,
        productId: product.id,
        coverageAmount: product.coverageAmount,
        status: 'PENDING_PAYMENT',
      },
    });

    await this.audit.log({
      userId,
      action: 'POLICY_CREATED',
      entityType: 'Policy',
      entityId: policy.id,
      metadata: { productId: product.id, policyNumber: policy.policyNumber },
    });

    return policy;
  }

  /**
   * STUB: marks a policy active as if premium payment succeeded.
   * Replace the body of this method once mobile money integration lands -
   * it should instead be called from the payment provider's webhook
   * after verifying the transaction, not invoked directly by the client.
   */
  async confirmPayment(policyId: string, userId: string) {
    const policy = await this.prisma.policy.findUnique({ where: { id: policyId }, include: { product: true } });
    if (!policy) {
      throw new NotFoundException('Policy not found');
    }
    if (policy.status !== 'PENDING_PAYMENT') {
      throw new BadRequestException(`Policy is not awaiting payment (current status: ${policy.status})`);
    }

    const now = new Date();
    const endDate = new Date(now);
    endDate.setMonth(endDate.getMonth() + 6); // placeholder season length until season dates are wired in properly

    const updated = await this.prisma.policy.update({
      where: { id: policy.id },
      data: {
        status: 'ACTIVE',
        startDate: now,
        endDate,
        premiumPaid: policy.product.premiumAmount,
      },
    });

    await this.audit.log({
      userId,
      action: 'POLICY_ACTIVATED',
      entityType: 'Policy',
      entityId: policy.id,
      metadata: { premiumPaid: Number(policy.product.premiumAmount) },
    });

    return updated;
  }

  async findByFarmer(farmerId: string) {
    return this.prisma.policy.findMany({
      where: { farmerId },
      include: { product: true },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findById(id: string) {
    const policy = await this.prisma.policy.findUnique({
      where: { id },
      include: { product: true, triggerEvents: true, payouts: true },
    });
    if (!policy) {
      throw new NotFoundException('Policy not found');
    }
    return policy;
  }

  async findActiveByDistrict(district: string) {
    return this.prisma.policy.findMany({
      where: {
        status: 'ACTIVE',
        product: { district },
      },
      include: { product: true, farmer: true },
    });
  }

  private generatePolicyNumber(): string {
    const year = new Date().getFullYear();
    const random = Math.floor(100000 + Math.random() * 900000);
    return `AP-${year}-${random}`;
  }
}

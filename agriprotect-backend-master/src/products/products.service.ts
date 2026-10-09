import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { CreateProductDto } from './dto/create-product.dto';

@Injectable()
export class ProductsService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async create(dto: CreateProductDto, actingUserId: string) {
    const product = await this.prisma.insuranceProduct.create({ data: dto });

    await this.audit.log({
      userId: actingUserId,
      action: 'PRODUCT_CREATED',
      entityType: 'InsuranceProduct',
      entityId: product.id,
      metadata: dto as unknown as Record<string, unknown>,
    });

    return product;
  }

  async findActive(filters?: { district?: string; farmType?: string }) {
    return this.prisma.insuranceProduct.findMany({
      where: {
        isActive: true,
        ...(filters?.district && { district: filters.district }),
        ...(filters?.farmType && { farmType: filters.farmType as any }),
      },
    });
  }

  async findById(id: string) {
    const product = await this.prisma.insuranceProduct.findUnique({ where: { id } });
    if (!product) {
      throw new NotFoundException('Insurance product not found');
    }
    return product;
  }

  async suspend(id: string, actingUserId: string) {
    const product = await this.findById(id);
    const updated = await this.prisma.insuranceProduct.update({
      where: { id: product.id },
      data: { isActive: false },
    });

    await this.audit.log({
      userId: actingUserId,
      action: 'PRODUCT_SUSPENDED',
      entityType: 'InsuranceProduct',
      entityId: product.id,
    });

    return updated;
  }
}

import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';

@Injectable()
export class FarmersService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async findByUserId(userId: string) {
    const farmer = await this.prisma.farmer.findUnique({
      where: { userId },
      include: { cooperative: true },
    });
    if (!farmer) {
      throw new NotFoundException('Farmer profile not found');
    }
    return farmer;
  }

  async findById(id: string) {
    const farmer = await this.prisma.farmer.findUnique({
      where: { id },
      include: { cooperative: true, policies: true },
    });
    if (!farmer) {
      throw new NotFoundException('Farmer not found');
    }
    return farmer;
  }

  async listByDistrict(district: string) {
    return this.prisma.farmer.findMany({ where: { district } });
  }

  async getDashboard(userId: string) {
    const farmer = await this.findByUserId(userId);
    const activePolicy = await this.prisma.policy.findFirst({
      where: {
        farmerId: farmer.id,
        status: { in: ['ACTIVE', 'PENDING_PAYMENT'] },
      },
      include: { product: true },
      orderBy: { createdAt: 'desc' },
    });

    const latestWeather = await this.prisma.weatherReading.findFirst({
      where: { district: farmer.district },
      orderBy: { recordedAt: 'desc' },
    });

    const recentPayouts = await this.prisma.payout.findMany({
      where: { policy: { farmerId: farmer.id } },
      orderBy: { createdAt: 'desc' },
      take: 5,
    });

    const alerts: any[] = [];
    if (latestWeather) {
      const rain = Number(latestWeather.rainfallMm);
      if (rain < 30) {
        alerts.push({
          id: 'alert-drought-1',
          district: farmer.district,
          alertType: 'DROUGHT',
          severity: 'HIGH',
          title: 'Drought Warning',
          description: `Rainfall is currently low (${rain.toFixed(1)} mm) in ${farmer.district}. Keep irrigation ready.`,
          isActive: true,
        });
      } else if (rain > 200) {
        alerts.push({
          id: 'alert-flood-1',
          district: farmer.district,
          alertType: 'FLOOD',
          severity: 'CRITICAL',
          title: 'Flood Alert',
          description: `Heavy rainfall recorded (${rain.toFixed(1)} mm) in ${farmer.district}. Watch drainage channels.`,
          isActive: true,
        });
      }
    }

    return {
      farmer: {
        id: farmer.id,
        fullName: farmer.fullName,
        district: farmer.district,
      },
      activePolicy: activePolicy
        ? {
            id: activePolicy.id,
            policyNumber: activePolicy.policyNumber,
            productName: activePolicy.product.name,
            coverageAmount: activePolicy.coverageAmount,
            premiumPaid: activePolicy.premiumPaid,
            status: activePolicy.status,
            startDate: activePolicy.startDate,
            endDate: activePolicy.endDate,
          }
        : null,
      weather: {
        district: farmer.district,
        rainfallMm: latestWeather ? Number(latestWeather.rainfallMm) : 45.2,
        tempCelsius: latestWeather && latestWeather.tempCelsius != null ? Number(latestWeather.tempCelsius) : 26.4,
        soilMoisturePct: latestWeather && latestWeather.soilMoisturePct != null ? Number(latestWeather.soilMoisturePct) : 38.0,
        recordedAt: latestWeather ? latestWeather.recordedAt.toISOString() : new Date().toISOString(),
      },
      alerts,
      recentPayouts: recentPayouts.map((p) => ({
        id: p.id,
        amount: Number(p.amount),
        status: p.status,
        createdAt: p.createdAt.toISOString(),
      })),
    };
  }

  async searchFarmers(query: { search?: string; district?: string; page?: number; limit?: number }) {
    const page = Math.max(1, Number(query.page || 1));
    const limit = Math.max(1, Number(query.limit || 20));
    const skip = (page - 1) * limit;

    const where: any = {};
    if (query.district) {
      where.district = query.district;
    }
    if (query.search) {
      where.OR = [
        { fullName: { contains: query.search, mode: 'insensitive' } },
        { nrcNumber: { contains: query.search, mode: 'insensitive' } },
        { mobileMoneyNumber: { contains: query.search, mode: 'insensitive' } },
      ];
    }

    const [total, data] = await Promise.all([
      this.prisma.farmer.count({ where }),
      this.prisma.farmer.findMany({
        where,
        include: { user: true, cooperative: true },
        skip,
        take: limit,
        orderBy: { createdAt: 'desc' },
      }),
    ]);

    return {
      data,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit) || 1,
      },
    };
  }

  async updateProfile(
    userId: string,
    data: {
      farmType?: 'CROP' | 'LIVESTOCK' | 'MIXED';
      cropType?: string;
      livestockType?: string;
      farmSizeHectares?: number;
      mobileMoneyNumber?: string;
      preferredLanguage?: string;
    },
  ) {
    const farmer = await this.findByUserId(userId);

    const updated = await this.prisma.farmer.update({
      where: { id: farmer.id },
      data,
    });

    await this.audit.log({
      userId,
      action: 'FARMER_PROFILE_UPDATED',
      entityType: 'Farmer',
      entityId: farmer.id,
      metadata: data,
    });

    return updated;
  }
}


import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ScheduleModule } from '@nestjs/schedule';
import { BullModule } from '@nestjs/bullmq';
import { PrismaModule } from './prisma/prisma.module';
import { AuthModule } from './auth/auth.module';
import { FarmersModule } from './farmers/farmers.module';
import { ProductsModule } from './products/products.module';
import { PoliciesModule } from './policies/policies.module';
import { WeatherModule } from './weather/weather.module';
import { TriggersModule } from './triggers/triggers.module';
import { PayoutsModule } from './payouts/payouts.module';
import { AuditModule } from './audit/audit.module';
import { ReportsModule } from './reports/reports.module';
import { SettingsModule } from './settings/settings.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    ScheduleModule.forRoot(),
    BullModule.forRoot({
      connection: {
        host: process.env.REDIS_HOST ?? 'localhost',
        port: Number(process.env.REDIS_PORT ?? 6379),
      },
    }),
    PrismaModule,
    AuditModule,
    AuthModule,
    FarmersModule,
    ProductsModule,
    PoliciesModule,
    WeatherModule,
    TriggersModule,
    PayoutsModule,
    ReportsModule,
    SettingsModule,
  ],
})
export class AppModule {}

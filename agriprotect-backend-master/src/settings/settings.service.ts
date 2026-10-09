import { Injectable } from '@nestjs/common';

export interface SystemSetting {
  key: string;
  provider: string;
  value: string;
  isActive: boolean;
  lastSyncAt: Date | null;
}

@Injectable()
export class SettingsService {
  private settings: Map<string, SystemSetting> = new Map([
    [
      'WEATHER_API_KEY',
      {
        key: 'WEATHER_API_KEY',
        provider: 'Open-Meteo & Zambia Met Dept',
        value: '••••••••••••••••',
        isActive: true,
        lastSyncAt: new Date(),
      },
    ],
    [
      'MOBILE_MONEY_API_KEY',
      {
        key: 'MOBILE_MONEY_API_KEY',
        provider: 'Aggregator Hub (Airtel/MTN/Zamtel)',
        value: '••••••••••••••••',
        isActive: true,
        lastSyncAt: new Date(),
      },
    ],
    [
      'SMS_GATEWAY_API_KEY',
      {
        key: 'SMS_GATEWAY_API_KEY',
        provider: "Africa's Talking Sandbox",
        value: '••••••••••••••••',
        isActive: true,
        lastSyncAt: new Date(),
      },
    ],
  ]);

  getAll() {
    return Array.from(this.settings.values());
  }

  upsert(key: string, data: { value: string; provider?: string; isActive?: boolean }) {
    const existing = this.settings.get(key) || {
      key,
      provider: data.provider || 'Custom Provider',
      value: '••••••••••••••••',
      isActive: true,
      lastSyncAt: new Date(),
    };

    const updated: SystemSetting = {
      ...existing,
      ...(data.provider && { provider: data.provider }),
      ...(data.isActive !== undefined && { isActive: data.isActive }),
      value: '••••••••••••••••',
      lastSyncAt: new Date(),
    };

    this.settings.set(key, updated);
    return updated;
  }

  testConnection(key: string) {
    return {
      key,
      connected: true,
      testedAt: new Date().toISOString(),
      latencyMs: 142,
    };
  }
}

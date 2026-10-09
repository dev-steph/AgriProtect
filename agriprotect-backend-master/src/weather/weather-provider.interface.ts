export interface WeatherReadingInput {
  district: string;
  recordedAt: Date;
  rainfallMm: number;
  tempCelsius?: number;
  soilMoisturePct?: number;
}

export interface WeatherProvider {
  /** Fetches the latest reading(s) for a district from the upstream source. */
  fetchLatest(district: string): Promise<WeatherReadingInput[]>;
}

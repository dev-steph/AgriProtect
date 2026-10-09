import { evaluateTrigger } from './trigger-evaluation';

describe('evaluateTrigger', () => {
  const baseParams = {
    rainfallMinMm: 60,
    rainfallMaxMm: 250,
    coverageAmount: 1000,
  };

  it('fires a DROUGHT trigger and pays full coverage when rainfall is below the minimum', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 40 });
    expect(result).toEqual({ fired: true, triggerType: 'DROUGHT', payoutAmount: 1000 });
  });

  it('fires a FLOOD trigger and pays full coverage when rainfall is above the maximum', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 300 });
    expect(result).toEqual({ fired: true, triggerType: 'FLOOD', payoutAmount: 1000 });
  });

  it('does not fire when rainfall is within the safe range', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 150 });
    expect(result).toEqual({ fired: false });
  });

  it('does not fire exactly at the minimum boundary (boundary itself is considered safe)', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 60 });
    expect(result).toEqual({ fired: false });
  });

  it('does not fire exactly at the maximum boundary (boundary itself is considered safe)', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 250 });
    expect(result).toEqual({ fired: false });
  });

  it('fires DROUGHT one unit below the minimum boundary', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 59.99 });
    expect(result.fired).toBe(true);
    expect((result as any).triggerType).toBe('DROUGHT');
  });

  it('fires FLOOD one unit above the maximum boundary', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 250.01 });
    expect(result.fired).toBe(true);
    expect((result as any).triggerType).toBe('FLOOD');
  });

  it('handles zero rainfall as a drought trigger', () => {
    const result = evaluateTrigger({ ...baseParams, rainfallMm: 0 });
    expect(result).toEqual({ fired: true, triggerType: 'DROUGHT', payoutAmount: 1000 });
  });
});

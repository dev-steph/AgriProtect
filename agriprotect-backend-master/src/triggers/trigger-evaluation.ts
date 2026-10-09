export type TriggerEvaluation =
  | { fired: false }
  | { fired: true; triggerType: 'DROUGHT' | 'FLOOD'; payoutAmount: number };

/**
 * Pure function: given a rainfall reading and a product's configured
 * thresholds, decides whether a trigger fires and what the payout should be.
 *
 * Kept deliberately dependency-free (no Prisma, no HTTP) so it can be
 * unit tested in isolation - this is the one piece of logic in the whole
 * system where a bug means a farmer is paid wrongly or not at all, so it
 * gets tested before anything is trusted to call it.
 */
export function evaluateTrigger(params: {
  rainfallMm: number;
  rainfallMinMm: number;
  rainfallMaxMm: number;
  coverageAmount: number;
}): TriggerEvaluation {
  const { rainfallMm, rainfallMinMm, rainfallMaxMm, coverageAmount } = params;

  if (rainfallMm < rainfallMinMm) {
    return { fired: true, triggerType: 'DROUGHT', payoutAmount: coverageAmount };
  }

  if (rainfallMm > rainfallMaxMm) {
    return { fired: true, triggerType: 'FLOOD', payoutAmount: coverageAmount };
  }

  return { fired: false };
}

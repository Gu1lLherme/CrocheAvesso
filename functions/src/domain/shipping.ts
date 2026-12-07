export interface ShippingRate {
  id?: string;
  label: string;
  regionUF: string[];
  priceCents: number;
  estimatedDays: number;
}

export interface PublicSettings {
  pickup?: {enabled?: boolean; address?: string};
  shippingRates?: ShippingRate[];
  freeShippingOverCents?: number | null;
  termsVersion?: string;
}

export interface ShippingQuote {
  label: string;
  priceCents: number;
  days: number;
}

/**
 * Frete para a UF: primeira faixa que casa (regionUF vazio = todas as UFs).
 * Mesma regra de ShippingConfig.rateFor no app Flutter. `null` = não entregamos lá.
 */
export function quoteShipping(settings: PublicSettings, uf: string, subtotalCents: number): ShippingQuote | null {
  const rates = settings.shippingRates ?? [];
  const state = uf.trim().toUpperCase();
  for (const r of rates) {
    if (r.regionUF.length === 0 || r.regionUF.includes(state)) {
      const free = typeof settings.freeShippingOverCents === "number" && subtotalCents >= settings.freeShippingOverCents;
      return {label: r.label, priceCents: free ? 0 : r.priceCents, days: r.estimatedDays ?? 0};
    }
  }
  return null;
}

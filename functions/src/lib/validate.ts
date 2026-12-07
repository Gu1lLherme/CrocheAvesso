import {invalid} from "./errors";

export function asObject(v: unknown, what = "dados"): Record<string, unknown> {
  if (typeof v !== "object" || v === null || Array.isArray(v)) throw invalid(`Informe ${what}.`);
  return v as Record<string, unknown>;
}

export function str(v: unknown, field: string, opts: {min?: number; max?: number; optional?: boolean} = {}): string {
  if (v === undefined || v === null || v === "") {
    if (opts.optional) return "";
    throw invalid(`Campo obrigatório: ${field}.`);
  }
  if (typeof v !== "string") throw invalid(`Campo inválido: ${field}.`);
  const s = v.trim();
  if (s.length < (opts.min ?? 1) || s.length > (opts.max ?? 500)) throw invalid(`Campo inválido: ${field}.`);
  return s;
}

export function int(v: unknown, field: string, min: number, max: number): number {
  if (typeof v !== "number" || !Number.isInteger(v) || v < min || v > max) {
    throw invalid(`Valor inválido para ${field} (entre ${min} e ${max}).`);
  }
  return v;
}

export function oneOf<T extends string>(v: unknown, field: string, allowed: readonly T[]): T {
  if (typeof v !== "string" || !allowed.includes(v as T)) throw invalid(`Valor inválido para ${field}.`);
  return v as T;
}

/** CPF com dígitos verificadores. */
export function isValidCpf(input: string): boolean {
  const d = input.replace(/\D/g, "");
  if (d.length !== 11 || /^(\d)\1{10}$/.test(d)) return false;
  const digit = (len: number) => {
    let sum = 0;
    for (let i = 0; i < len; i++) sum += Number(d[i]) * (len + 1 - i);
    const r = (sum * 10) % 11;
    return r === 10 ? 0 : r;
  };
  return digit(9) === Number(d[9]) && digit(10) === Number(d[10]);
}

export const onlyDigits = (s: string) => s.replace(/\D/g, "");

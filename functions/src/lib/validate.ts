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

const DDDS = new Set([
  11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 27, 28, 31, 32, 33, 34, 35, 37, 38, 41, 42, 43,
  44, 45, 46, 47, 48, 49, 51, 53, 54, 55, 61, 62, 63, 64, 65, 66, 67, 68, 69, 71, 73, 74, 75, 77,
  79, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92, 93, 94, 95, 96, 97, 98, 99,
]);

const UFS = new Set([
  "AC", "AL", "AP", "AM", "BA", "CE", "DF", "ES", "GO", "MA", "MT", "MS", "MG", "PA",
  "PB", "PR", "PE", "PI", "RJ", "RN", "RS", "RO", "RR", "SC", "SP", "SE", "TO",
]);

export const isValidUf = (uf: string) => UFS.has(uf.toUpperCase());

/** Telefone BR só com dígitos: DDD válido + fixo (10) ou celular com 9 (11). Espelha o app (Validators.phone). */
export function isValidBrPhone(d: string): boolean {
  if (d.length !== 10 && d.length !== 11) return false;
  if (!DDDS.has(Number(d.slice(0, 2)))) return false;
  if (/^(\d)\1+$/.test(d.slice(2))) return false;
  return d.length === 11 ? d[2] === "9" : /[2-5]/.test(d[2]);
}

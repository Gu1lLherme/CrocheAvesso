/** Mercado Pago trabalha em reais (decimal); nós, em centavos inteiros. */
export const centsToReais = (cents: number) => Math.round(cents) / 100;

/** Percentual inteiro sobre centavos, arredondando para baixo (igual ao Dart). */
export const percentOf = (cents: number, percent: number) => Math.floor((cents * percent) / 100);

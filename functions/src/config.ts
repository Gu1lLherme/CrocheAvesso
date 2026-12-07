import {setGlobalOptions} from "firebase-functions";
import {defineSecret, defineString} from "firebase-functions/params";

/** Região das funções. Deve ser igual a `functionsRegion` no app Flutter. */
export const REGION = "southamerica-east1";

setGlobalOptions({region: REGION, maxInstances: 10});

/** Segredos do Mercado Pago (firebase functions:secrets:set ...). "TODO" = ainda não configurado. */
export const MP_ACCESS_TOKEN = defineSecret("MP_ACCESS_TOKEN");
export const MP_WEBHOOK_SECRET = defineSecret("MP_WEBHOOK_SECRET");

/** URL pública do webhook; por padrão a URL cloudfunctions.net da própria função. */
export const WEBHOOK_URL = defineString("WEBHOOK_URL", {default: ""});

export const PLACEHOLDER_SECRET = "TODO";

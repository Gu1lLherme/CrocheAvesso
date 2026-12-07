/**
 * Cloud Functions da Crochê Avesso.
 * Contrato (entradas/saídas) em docs/06-firebase-setup.md. Região: ver config.ts.
 */
import "./config";

// Pedidos
export {createOrder} from "./orders/createOrder";
export {cancelOrder} from "./orders/cancelOrder";
export {updateOrderStatus} from "./orders/updateOrderStatus";

// Pagamentos (Mercado Pago)
export {createPayment} from "./payments/createPayment";
export {mpWebhook} from "./payments/mpWebhook";

// Encomendas personalizadas
export {sendQuote} from "./customRequests/sendQuote";
export {acceptQuote} from "./customRequests/acceptQuote";
export {declineQuote} from "./customRequests/declineQuote";
export {updateCustomRequestStatus} from "./customRequests/updateCustomRequestStatus";

// Usuários e rotinas
export {setUserRole} from "./users/setUserRole";
export {expireStale} from "./scheduled/expireStale";

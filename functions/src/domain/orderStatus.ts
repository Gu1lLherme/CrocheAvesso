/** Máquina de estados do pedido. Espelha apps/app/.../order_status.dart. */
export type OrderStatus =
  | "pending_payment" | "paid" | "preparing" | "ready_for_pickup" | "shipped"
  | "delivered" | "cancelled" | "expired" | "refunded";

const TRANSITIONS: Record<OrderStatus, readonly OrderStatus[]> = {
  pending_payment: ["paid", "cancelled", "expired"],
  paid: ["preparing", "refunded"],
  preparing: ["shipped", "ready_for_pickup", "refunded"],
  ready_for_pickup: ["delivered"],
  shipped: ["delivered"],
  delivered: ["refunded"],
  cancelled: [],
  expired: [],
  refunded: [],
};

export const canTransition = (from: OrderStatus, to: OrderStatus) => TRANSITIONS[from]?.includes(to) ?? false;

export const ORDER_STATUSES = Object.keys(TRANSITIONS) as OrderStatus[];

/** Estados que a equipe pode definir manualmente. `paid`/`refunded` vêm do webhook, `expired` do job. */
export const STAFF_SETTABLE: readonly OrderStatus[] = ["preparing", "shipped", "ready_for_pickup", "delivered", "cancelled"];

/** Pedido encerrado sem entrega (estoque já devolvido). */
export const isDead = (s: OrderStatus) => s === "cancelled" || s === "expired";

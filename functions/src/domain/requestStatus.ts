/** Máquina de estados da encomenda. Espelha apps/app/.../custom_request_status.dart. */
export type RequestStatus =
  | "new" | "in_review" | "quoted" | "accepted" | "in_production" | "ready" | "shipped"
  | "delivered" | "declined_by_customer" | "rejected_by_shop" | "expired" | "cancelled";

const TRANSITIONS: Record<RequestStatus, readonly RequestStatus[]> = {
  new: ["in_review", "rejected_by_shop", "cancelled"],
  in_review: ["quoted", "rejected_by_shop", "cancelled"],
  quoted: ["accepted", "declined_by_customer", "expired", "in_review", "cancelled"],
  accepted: ["in_production", "cancelled"],
  in_production: ["ready", "cancelled"],
  ready: ["shipped"],
  shipped: ["delivered"],
  delivered: [],
  declined_by_customer: [],
  rejected_by_shop: [],
  expired: [],
  cancelled: [],
};

export const canTransitionRequest = (from: RequestStatus, to: RequestStatus) => TRANSITIONS[from]?.includes(to) ?? false;

export const REQUEST_STATUSES = Object.keys(TRANSITIONS) as RequestStatus[];

/** Destinos que a equipe pode escolher direto (os demais têm função própria ou vêm do pagamento/pedido). */
export const STAFF_SETTABLE_REQUEST: readonly RequestStatus[] = ["in_review", "rejected_by_shop", "cancelled", "ready"];

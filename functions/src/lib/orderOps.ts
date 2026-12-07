import {DocumentReference, FieldValue, Transaction} from "firebase-admin/firestore";
import {db} from "./admin";

export interface OrderItemDoc {
  productId: string | null;
  name: string;
  imageUrl: string | null;
  unitCents: number;
  qty: number;
  trackStock: boolean;
}

/** Próximo número legível do pedido (counters/orders). Leia antes de qualquer escrita da transação. */
export async function readNextOrderNumber(tx: Transaction): Promise<{ref: DocumentReference; next: number}> {
  const ref = db.doc("counters/orders");
  const snap = await tx.get(ref);
  return {ref, next: ((snap.data()?.value as number | undefined) ?? 1000) + 1};
}

export function addOrderEvent(
  tx: Transaction,
  orderRef: DocumentReference,
  event: {from: string | null; to: string; actorUid: string; actorRole: string; note?: string}
): void {
  tx.set(orderRef.collection("events").doc(), {...event, at: FieldValue.serverTimestamp()});
}

/**
 * Lê os produtos de um pedido para devolver estoque (leituras). Só itens com estoque controlado.
 * Retorna uma função que aplica as escritas (chame depois de TODAS as leituras).
 */
export async function prepareStockRestore(tx: Transaction, items: OrderItemDoc[]): Promise<() => void> {
  const byProduct = new Map<string, number>();
  for (const i of items) {
    if (i.trackStock && i.productId) byProduct.set(i.productId, (byProduct.get(i.productId) ?? 0) + i.qty);
  }
  const refs = [...byProduct.keys()].map((id) => db.doc(`products/${id}`));
  const snaps = refs.length ? await tx.getAll(...refs) : [];
  return () => {
    snaps.forEach((s) => {
      if (s.exists) tx.update(s.ref, {stock: FieldValue.increment(byProduct.get(s.id) ?? 0), updatedAt: FieldValue.serverTimestamp()});
    });
  };
}

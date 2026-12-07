/// Máquina de estados do pedido (espelhada em `updateOrderStatus` nas Functions).
enum OrderStatus {
  pendingPayment,
  paid,
  preparing,
  readyForPickup,
  shipped,
  delivered,
  cancelled,
  expired,
  refunded;

  static const _transitions = <OrderStatus, Set<OrderStatus>>{
    pendingPayment: {paid, cancelled, expired},
    paid: {preparing, refunded},
    preparing: {shipped, readyForPickup, refunded},
    readyForPickup: {delivered},
    shipped: {delivered},
    delivered: {refunded},
    cancelled: {},
    expired: {},
    refunded: {},
  };

  bool canTransitionTo(OrderStatus next) =>
      _transitions[this]!.contains(next);

  /// Cliente só cancela antes de pagar.
  bool get customerCanCancel => this == pendingPayment;

  bool get isFinal => _transitions[this]!.isEmpty;
}

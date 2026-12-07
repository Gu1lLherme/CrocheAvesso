/// Máquina de estados do pedido (espelhada em `updateOrderStatus` nas Functions).
enum OrderStatus {
  pendingPayment('pending_payment'),
  paid('paid'),
  preparing('preparing'),
  readyForPickup('ready_for_pickup'),
  shipped('shipped'),
  delivered('delivered'),
  cancelled('cancelled'),
  expired('expired'),
  refunded('refunded');

  const OrderStatus(this.wire);

  /// Valor gravado no Firestore.
  final String wire;

  static OrderStatus fromWire(String? v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => pendingPayment);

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

  Set<OrderStatus> get nextStatuses => _transitions[this]!;

  bool canTransitionTo(OrderStatus next) => nextStatuses.contains(next);

  /// Cliente só cancela antes de pagar.
  bool get customerCanCancel => this == pendingPayment;

  bool get isFinal => nextStatuses.isEmpty;
}

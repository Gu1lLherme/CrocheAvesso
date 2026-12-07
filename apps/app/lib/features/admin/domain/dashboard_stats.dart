class DashboardStats {
  const DashboardStats({
    required this.ordersToPrepare,
    required this.ordersAwaitingPayment,
    required this.requestsToQuote,
    required this.lowStock,
  });
  final int ordersToPrepare;
  final int ordersAwaitingPayment;
  final int requestsToQuote;
  final int lowStock;
}

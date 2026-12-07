/// Estados da encomenda personalizada.
enum CustomRequestStatus {
  newRequest('new'),
  inReview('in_review'),
  quoted('quoted'),
  accepted('accepted'),
  inProduction('in_production'),
  ready('ready'),
  shipped('shipped'),
  delivered('delivered'),
  declinedByCustomer('declined_by_customer'),
  rejectedByShop('rejected_by_shop'),
  expired('expired'),
  cancelled('cancelled');

  const CustomRequestStatus(this.wire);
  final String wire;

  static CustomRequestStatus fromWire(String? v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => newRequest);

  static const _transitions = <CustomRequestStatus, Set<CustomRequestStatus>>{
    newRequest: {inReview, rejectedByShop, cancelled},
    inReview: {quoted, rejectedByShop, cancelled},
    quoted: {accepted, declinedByCustomer, expired, inReview, cancelled},
    accepted: {inProduction, cancelled},
    inProduction: {ready, cancelled},
    ready: {shipped},
    shipped: {delivered},
    delivered: {},
    declinedByCustomer: {},
    rejectedByShop: {},
    expired: {},
    cancelled: {},
  };

  Set<CustomRequestStatus> get nextStatuses => _transitions[this]!;

  bool canTransitionTo(CustomRequestStatus next) => nextStatuses.contains(next);
}

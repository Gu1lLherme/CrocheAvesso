/// Estados da encomenda personalizada.
enum CustomRequestStatus {
  newRequest,
  inReview,
  quoted,
  accepted,
  inProduction,
  ready,
  shipped,
  delivered,
  declinedByCustomer,
  rejectedByShop,
  expired,
  cancelled;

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

  bool canTransitionTo(CustomRequestStatus next) =>
      _transitions[this]!.contains(next);
}

import 'package:flutter/material.dart';

import '../app/design/tokens.dart';
import '../features/custom_orders/domain/entities/custom_request_status.dart';
import '../features/orders/domain/entities/order_status.dart';

/// Rótulo e cor de cada status (regra de cor: ver docs/05-design-system.md §3).
typedef StatusStyle = ({String label, Color bg, Color fg});

extension OrderStatusUi on OrderStatus {
  StatusStyle get style => switch (this) {
        OrderStatus.pendingPayment => (label: 'Aguardando pagamento', bg: AppColors.mustard100, fg: AppColors.ink900),
        OrderStatus.paid => (label: 'Pago', bg: AppColors.teal100, fg: AppColors.teal600),
        OrderStatus.preparing => (label: 'Em preparo', bg: AppColors.teal100, fg: AppColors.teal600),
        OrderStatus.readyForPickup => (label: 'Pronto para retirada', bg: AppColors.navy100, fg: AppColors.navy600),
        OrderStatus.shipped => (label: 'Enviado', bg: AppColors.navy100, fg: AppColors.navy600),
        OrderStatus.delivered => (label: 'Entregue', bg: AppColors.teal100, fg: AppColors.teal600),
        OrderStatus.cancelled => (label: 'Cancelado', bg: const Color(0xFFF9DEDC), fg: AppColors.danger),
        OrderStatus.expired => (label: 'Expirado', bg: const Color(0xFFF9DEDC), fg: AppColors.danger),
        OrderStatus.refunded => (label: 'Reembolsado', bg: AppColors.linen100, fg: AppColors.ink700),
      };
  String get label => style.label;
}

extension CustomRequestStatusUi on CustomRequestStatus {
  StatusStyle get style => switch (this) {
        CustomRequestStatus.newRequest => (label: 'Recebida', bg: AppColors.mustard100, fg: AppColors.ink900),
        CustomRequestStatus.inReview => (label: 'Em análise', bg: AppColors.mustard100, fg: AppColors.ink900),
        CustomRequestStatus.quoted => (label: 'Orçamento enviado', bg: AppColors.navy100, fg: AppColors.navy600),
        CustomRequestStatus.accepted => (label: 'Aceita', bg: AppColors.teal100, fg: AppColors.teal600),
        CustomRequestStatus.inProduction => (label: 'Em produção', bg: AppColors.teal100, fg: AppColors.teal600),
        CustomRequestStatus.ready => (label: 'Pronta', bg: AppColors.teal100, fg: AppColors.teal600),
        CustomRequestStatus.shipped => (label: 'Enviada', bg: AppColors.navy100, fg: AppColors.navy600),
        CustomRequestStatus.delivered => (label: 'Entregue', bg: AppColors.teal100, fg: AppColors.teal600),
        CustomRequestStatus.declinedByCustomer => (label: 'Recusada por você', bg: AppColors.linen100, fg: AppColors.ink700),
        CustomRequestStatus.rejectedByShop => (label: 'Não podemos fazer', bg: const Color(0xFFF9DEDC), fg: AppColors.danger),
        CustomRequestStatus.expired => (label: 'Orçamento expirado', bg: const Color(0xFFF9DEDC), fg: AppColors.danger),
        CustomRequestStatus.cancelled => (label: 'Cancelada', bg: const Color(0xFFF9DEDC), fg: AppColors.danger),
      };
  String get label => style.label;
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.style, {super.key});
  final StatusStyle style;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: style.bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Text(style.label, style: TextStyle(color: style.fg, fontWeight: FontWeight.w700, fontSize: 13)),
      );
}

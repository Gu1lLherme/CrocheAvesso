import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../../domain/entities/order.dart';
import '../providers/order_providers.dart';
import '../widgets_order_detail.dart';

class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({super.key, required this.orderId, this.backoffice = false});
  final String orderId;
  final bool backoffice;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => context.go(backoffice ? '/admin/pedidos' : '/conta/pedidos')),
          title: const Text('Pedido'),
        ),
        body: AsyncView<Order?>(
          value: ref.watch(orderProvider(orderId)),
          data: (o) => o == null
              ? const ErrorState(message: 'Pedido não encontrado.')
              : OrderDetailView(order: o, backoffice: backoffice),
        ),
      );
}

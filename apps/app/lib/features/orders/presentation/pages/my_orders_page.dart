import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../shared/status_ui.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../domain/entities/order.dart';
import '../providers/order_providers.dart';

class MyOrdersPage extends ConsumerWidget {
  const MyOrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Meus pedidos')),
        body: AsyncView<List<Order>>(
          value: ref.watch(myOrdersProvider),
          onRetry: () => ref.invalidate(myOrdersProvider),
          data: (orders) => orders.isEmpty
              ? EmptyState(
                  icon: Icons.receipt_long_outlined,
                  message: 'Você ainda não fez pedidos.',
                  action: FilledButton(onPressed: () => context.go('/loja'), child: const Text('Ver a loja')),
                )
              : PageBody(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => OrderTile(order: orders[i], onTap: () => context.go('/conta/pedidos/${orders[i].id}')),
                  ),
                ),
        ),
      );
}

class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, required this.onTap, this.showPayer = false});
  final Order order;
  final VoidCallback onTap;
  final bool showPayer;

  @override
  Widget build(BuildContext context) {
    final date = order.createdAt == null ? '' : DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt!);
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text('Pedido #${order.number} · ${order.total.format()}'),
        subtitle: Text([if (showPayer && order.payerName != null) order.payerName!, date].where((s) => s.isNotEmpty).join(' · ')),
        trailing: StatusChip(order.status.style),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/status_ui.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../../../orders/presentation/pages/my_orders_page.dart';
import '../../../orders/presentation/providers/order_providers.dart';

class AdminOrdersPage extends ConsumerWidget {
  const AdminOrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(orderStatusFilterProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pedidos')),
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8), children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: const Text('Todos'), selected: filter == null, onSelected: (_) => ref.read(orderStatusFilterProvider.notifier).set(null)),
            ),
            for (final s in OrderStatus.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(s.label), selected: filter == s, onSelected: (_) => ref.read(orderStatusFilterProvider.notifier).set(s)),
              ),
          ]),
        ),
        Expanded(
          child: AsyncView<List<Order>>(
            value: ref.watch(adminOrdersProvider),
            onRetry: () => ref.invalidate(adminOrdersProvider),
            data: (orders) => orders.isEmpty
                ? const EmptyState(message: 'Nenhum pedido neste filtro.')
                : PageBody(
                    maxWidth: 900,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => OrderTile(order: orders[i], showPayer: true, onTap: () => context.go('/admin/pedidos/${orders[i].id}')),
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

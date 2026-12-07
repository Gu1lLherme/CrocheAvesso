import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../../domain/dashboard_stats.dart';
import '../admin_providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Dashboard')),
        body: AsyncView<DashboardStats>(
          value: ref.watch(dashboardStatsProvider),
          onRetry: () => ref.invalidate(dashboardStatsProvider),
          data: (s) => PageBody(
            maxWidth: 960,
            child: GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                _StatCard('Pedidos a preparar', s.ordersToPrepare, Icons.inventory_2_outlined, '/admin/pedidos'),
                _StatCard('Aguardando pagamento', s.ordersAwaitingPayment, Icons.hourglass_bottom, '/admin/pedidos'),
                _StatCard('Encomendas a orçar', s.requestsToQuote, Icons.brush_outlined, '/admin/encomendas'),
                _StatCard('Estoque baixo', s.lowStock, Icons.warning_amber_outlined, '/admin/produtos'),
              ],
            ),
          ),
        ),
      );
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.label, this.value, this.icon, this.route);
  final String label;
  final int value;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: () => context.go(route),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Icon(icon),
              Text('$value', style: Theme.of(context).textTheme.displaySmall),
              Text(label),
            ]),
          ),
        ),
      );
}

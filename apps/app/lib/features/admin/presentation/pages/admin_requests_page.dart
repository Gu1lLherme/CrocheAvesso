import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/status_ui.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../custom_orders/domain/entities/custom_request.dart';
import '../../../custom_orders/domain/entities/custom_request_status.dart';
import '../../../custom_orders/presentation/pages/my_requests_page.dart';
import '../../../custom_orders/presentation/providers/custom_request_providers.dart';

class AdminRequestsPage extends ConsumerWidget {
  const AdminRequestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(requestStatusFilterProvider);
    final notifier = ref.read(requestStatusFilterProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Encomendas')),
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8), children: [
            Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: const Text('Todas'), selected: filter == null, onSelected: (_) => notifier.set(null))),
            for (final s in CustomRequestStatus.values)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(s.label), selected: filter == s, onSelected: (_) => notifier.set(s))),
          ]),
        ),
        Expanded(
          child: AsyncView<List<CustomRequest>>(
            value: ref.watch(adminRequestsProvider),
            onRetry: () => ref.invalidate(adminRequestsProvider),
            data: (items) => items.isEmpty
                ? const EmptyState(message: 'Nenhuma encomenda neste filtro.')
                : PageBody(
                    maxWidth: 900,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => RequestTile(request: items[i], showCustomer: true, onTap: () => context.go('/admin/encomendas/${items[i].id}')),
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

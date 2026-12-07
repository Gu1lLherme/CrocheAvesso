import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../shared/status_ui.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../domain/entities/custom_request.dart';
import '../providers/custom_request_providers.dart';

class MyRequestsPage extends ConsumerWidget {
  const MyRequestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Minhas encomendas')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.go('/encomenda/nova'),
          icon: const Icon(Icons.add),
          label: const Text('Nova encomenda'),
        ),
        body: AsyncView<List<CustomRequest>>(
          value: ref.watch(myRequestsProvider),
          onRetry: () => ref.invalidate(myRequestsProvider),
          data: (items) => items.isEmpty
              ? const EmptyState(icon: Icons.brush_outlined, message: 'Você ainda não fez encomendas personalizadas.')
              : PageBody(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => RequestTile(request: items[i], onTap: () => context.go('/conta/encomendas/${items[i].id}')),
                  ),
                ),
        ),
      );
}

class RequestTile extends StatelessWidget {
  const RequestTile({super.key, required this.request, required this.onTap, this.showCustomer = false});
  final CustomRequest request;
  final VoidCallback onTap;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final date = r.createdAt == null ? '' : DateFormat('dd/MM/yyyy').format(r.createdAt!);
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(r.spec.pieceType),
        subtitle: Text([if (showCustomer) r.contactName, date, r.spec.description.split('\n').last].where((s) => s.isNotEmpty).join(' · '),
            maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: StatusChip(r.status.style),
      ),
    );
  }
}

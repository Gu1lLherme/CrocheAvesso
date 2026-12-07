import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/status_ui.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/product_image.dart';
import '../domain/entities/order.dart';
import '../domain/entities/order_status.dart';
import 'providers/order_providers.dart';

/// Detalhe do pedido, usado pelo cliente e pelo painel (`backoffice` mostra as ações de status).
class OrderDetailView extends ConsumerStatefulWidget {
  const OrderDetailView({super.key, required this.order, this.backoffice = false});
  final Order order;
  final bool backoffice;

  @override
  ConsumerState<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends ConsumerState<OrderDetailView> {
  final _tracking = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _tracking.dispose();
    super.dispose();
  }

  Future<void> _run(Future<dynamic> Function() op) async {
    setState(() => _busy = true);
    final r = await op();
    if (!mounted) return;
    setState(() => _busy = false);
    r.when(success: (_) => showMessage(context, 'Atualizado.'), failure: (f) => showFailure(context, f));
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final theme = Theme.of(context);
    final repo = ref.read(orderRepositoryProvider);
    final date = o.createdAt == null ? '' : DateFormat('dd/MM/yyyy HH:mm').format(o.createdAt!);

    return PageBody(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: Text('Pedido #${o.number}', style: theme.textTheme.headlineSmall)),
          StatusChip(o.status.style),
        ]),
        Text(date),
        if (o.payerName != null && widget.backoffice) Text('Cliente: ${o.payerName}'),
        const SizedBox(height: 16),
        for (final i in o.items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(width: 56, height: 56, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: ProductImage(i.imageUrl))),
            title: Text(i.name),
            subtitle: Text('${i.qty} × ${i.unit.format()}'),
            trailing: Text(i.subtotal.format()),
          ),
        const Divider(),
        _row('Subtotal', o.subtotal.format()),
        _row('Frete', o.shipping.cents == 0 ? 'Grátis' : o.shipping.format()),
        _row('Total', o.total.format(), bold: true),
        if (o.isCustom && o.paid.cents > 0) _row('Pago', o.paid.format()),
        const SizedBox(height: 16),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(o.isPickup ? Icons.storefront_outlined : Icons.local_shipping_outlined),
          title: Text(o.isPickup ? 'Retirada no ateliê' : 'Entrega'),
          subtitle: Text(o.addressSummary ?? ''),
        ),
        if (o.trackingCode != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.qr_code_2),
            title: const Text('Código de rastreio'),
            subtitle: SelectableText(o.trackingCode!),
          ),
        if (o.customRequestId != null)
          TextButton(
            onPressed: () => context.go(widget.backoffice ? '/admin/encomendas/${o.customRequestId}' : '/conta/encomendas/${o.customRequestId}'),
            child: const Text('Ver encomenda de origem'),
          ),
        if (!widget.backoffice && o.status == OrderStatus.pendingPayment) ...[
          const SizedBox(height: 8),
          FilledButton(onPressed: () => context.go('/checkout/pix/${o.id}'), child: const Text('Pagar agora')),
          OutlinedButton(
            onPressed: _busy ? null : () => _run(() => repo.cancel(o.id)),
            child: const Text('Cancelar pedido'),
          ),
        ],
        if (!widget.backoffice && o.hasBalanceDue) ...[
          const SizedBox(height: 8),
          Text('Saldo a pagar: ${o.balance.format()}', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          FilledButton(onPressed: () => context.go('/checkout/pix/${o.id}'), child: const Text('Pagar saldo')),
        ],
        if (widget.backoffice && o.status.nextStatuses.isNotEmpty) ...[
          const Divider(height: 32),
          Text('Atualizar status', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (o.status == OrderStatus.preparing)
            TextField(controller: _tracking, decoration: const InputDecoration(labelText: 'Código de rastreio (ao enviar)')),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final next in o.status.nextStatuses.where((s) => s != OrderStatus.paid && s != OrderStatus.expired && s != OrderStatus.refunded))
              FilledButton.tonal(
                onPressed: _busy ? null : () => _run(() => repo.updateStatus(o.id, next, trackingCode: _tracking.text.trim())),
                child: Text('→ ${next.label}'),
              ),
          ]),
        ],
      ]),
    );
  }

  Widget _row(String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(l, style: bold ? const TextStyle(fontWeight: FontWeight.w700) : null),
          Text(v, style: bold ? const TextStyle(fontWeight: FontWeight.w700) : null),
        ]),
      );
}

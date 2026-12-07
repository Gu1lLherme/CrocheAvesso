import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../shared/widgets/async_view.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../../../orders/presentation/providers/order_providers.dart';

/// Mostra o Pix e reage sozinha à confirmação (o webhook atualiza `orders/{id}`).
class PixPage extends ConsumerWidget {
  const PixPage({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    // Só interessa um Pix ainda em aberto (encomendas têm sinal e saldo, cada um com seu Pix).
    final latest = ref.watch(pixPaymentProvider(orderId)).value;
    final payment = latest?.status == 'pending' ? latest : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Pagamento')),
      body: AsyncView<Order?>(
        value: order,
        data: (o) {
          if (o == null) return const ErrorState(message: 'Pedido não encontrado.');
          return PageBody(
            maxWidth: 480,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: switch (o.status) {
                _ when o.awaitsPayment => _pending(context, ref, o, payment),
                OrderStatus.expired || OrderStatus.cancelled => [
                  const Icon(Icons.timer_off_outlined, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    'Este pedido ${o.status == OrderStatus.expired ? 'expirou' : 'foi cancelado'}.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => context.go('/loja'), child: const Text('Voltar à loja')),
                ],
                _ => [
                  Icon(Icons.check_circle, size: 64, color: Theme.of(context).colorScheme.secondary),
                  const SizedBox(height: 12),
                  Text(
                    'Pagamento confirmado!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text('Pedido #${o.number}', textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => context.go('/conta/pedidos/${o.id}'),
                    child: const Text('Acompanhar pedido'),
                  ),
                ],
              },
            ),
          );
        },
      ),
    );
  }

  List<Widget> _pending(BuildContext context, WidgetRef ref, Order o, PixPayment? p) {
    final code = p?.qrCode;
    return [
      Text(
        o.hasBalanceDue
            ? 'Pedido #${o.number} · saldo ${o.balance.format()}'
            : 'Pedido #${o.number} · ${(p?.amount ?? o.total).format()}',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 16),
      if (code == null) ...[
        const Text('Ainda não geramos o código Pix deste pedido.', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () async {
            final r = await ref.read(orderRepositoryProvider).createPixPayment(o.id);
            if (context.mounted) r.when(success: (_) {}, failure: (f) => showFailure(context, f));
          },
          child: const Text('Gerar Pix'),
        ),
      ] else ...[
        if (p?.qrCodeBase64 != null)
          Center(child: Image.memory(base64Decode(p!.qrCodeBase64!), width: 240, height: 240, gaplessPlayback: true)),
        const SizedBox(height: 12),
        Text('Escaneie o QR Code ou use o código copia-e-cola no app do seu banco.', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        SelectableText(code, maxLines: 3, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: code));
            if (context.mounted) showMessage(context, 'Código copiado.');
          },
          icon: const Icon(Icons.copy),
          label: const Text('Copiar código'),
        ),
        if (p?.expiresAt != null) ...[
          const SizedBox(height: 12),
          Text('Válido até ${DateFormat('HH:mm').format(p!.expiresAt!)}', textAlign: TextAlign.center),
        ],
        const SizedBox(height: 16),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 8),
            Text('Aguardando confirmação do pagamento…'),
          ],
        ),
      ],
    ];
  }
}

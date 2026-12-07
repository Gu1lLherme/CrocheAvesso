import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/product_image.dart';
import '../providers/cart_controller.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(cartProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final cart = ref.read(cartProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Carrinho')),
      body: items.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              message: 'Seu carrinho está vazio.',
              action: FilledButton(onPressed: () => context.go('/loja'), child: const Text('Ver a loja')),
            )
          : PageBody(
              child: Column(children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 24),
                    itemBuilder: (_, i) {
                      final c = items[i];
                      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: ClipRRect(borderRadius: BorderRadius.circular(8), child: ProductImage(c.product.cover)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.product.name, style: Theme.of(context).textTheme.titleMedium),
                            Text(c.product.price.format()),
                            const SizedBox(height: 4),
                            Row(children: [
                              IconButton(
                                tooltip: 'Diminuir',
                                onPressed: () => cart.setQty(c.product.id, c.qty - 1),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('${c.qty}', style: Theme.of(context).textTheme.titleMedium),
                              IconButton(
                                tooltip: 'Aumentar',
                                onPressed: c.qty >= c.maxQty ? null : () => cart.setQty(c.product.id, c.qty + 1),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                              const Spacer(),
                              TextButton(onPressed: () => cart.remove(c.product.id), child: const Text('Remover')),
                            ]),
                            if (c.product.trackStock && c.qty >= c.maxQty)
                              Text('Máximo disponível em estoque',
                                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13)),
                          ]),
                        ),
                        const SizedBox(width: 8),
                        Text(c.subtotal.format(), style: Theme.of(context).textTheme.titleMedium),
                      ]);
                    },
                  ),
                ),
                Material(
                  elevation: 8,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('Subtotal'),
                        Text(subtotal.format(), style: Theme.of(context).textTheme.titleLarge),
                      ]),
                      const Text('Frete calculado no checkout.', style: TextStyle(fontSize: 13)),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(onPressed: () => context.go('/checkout'), child: const Text('Finalizar compra')),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
    );
  }
}

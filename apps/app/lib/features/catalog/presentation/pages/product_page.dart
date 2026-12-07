import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/product_image.dart';
import '../../../cart/presentation/providers/cart_controller.dart';
import '../../domain/entities/product.dart';
import '../providers/catalog_providers.dart';

class ProductPage extends ConsumerWidget {
  const ProductPage({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productBySlugProvider(slug));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/loja')),
        title: Text(product.value?.name ?? 'Produto'),
      ),
      body: AsyncView<Product>(
        value: product,
        onRetry: () => ref.invalidate(productBySlugProvider(slug)),
        data: (p) => _ProductView(product: p),
      ),
    );
  }
}

class _ProductView extends ConsumerStatefulWidget {
  const _ProductView({required this.product});
  final Product product;

  @override
  ConsumerState<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends ConsumerState<_ProductView> {
  int _image = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 800;

    final gallery = Column(children: [
      AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ProductImage(p.images.isEmpty ? null : p.images[_image]),
        ),
      ),
      if (p.images.length > 1)
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(top: 8),
            itemCount: p.images.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => setState(() => _image = i),
              child: AspectRatio(
                aspectRatio: 1,
                child: Opacity(opacity: i == _image ? 1 : .6, child: ProductImage(p.images[i])),
              ),
            ),
          ),
        ),
    ]);

    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(p.name, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 8),
      Row(children: [
        Text(p.price.format(), style: theme.textTheme.headlineSmall),
        if (p.isOnSale) ...[
          const SizedBox(width: 8),
          Text(p.compareAt!.format(),
              style: const TextStyle(decoration: TextDecoration.lineThrough)),
        ],
      ]),
      const SizedBox(height: 4),
      Text(
        p.isAvailable
            ? (p.trackStock ? '${p.stock} em estoque' : 'Feito sob demanda · ${p.leadTimeDays} dias')
            : 'Esgotado',
        style: TextStyle(color: p.isAvailable ? theme.colorScheme.secondary : theme.colorScheme.error),
      ),
      const SizedBox(height: 16),
      Text(p.description),
      const SizedBox(height: 24),
      FilledButton.icon(
        onPressed: p.isAvailable
            ? () {
                final ok = ref.read(cartProvider.notifier).add(p);
                showMessage(context, ok ? 'Adicionado ao carrinho.' : 'Quantidade máxima em estoque atingida.');
              }
            : null,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Adicionar ao carrinho'),
      ),
      if (p.customizable) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.go('/encomenda/nova?produto=${p.slug}'),
          icon: const Icon(Icons.brush_outlined),
          label: const Text('Personalizar este produto'),
        ),
      ],
    ]);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: PageBody(
        maxWidth: 1000,
        child: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: gallery),
                const SizedBox(width: 32),
                Expanded(child: info),
              ])
            : Column(children: [gallery, const SizedBox(height: 16), info]),
      ),
    );
  }
}

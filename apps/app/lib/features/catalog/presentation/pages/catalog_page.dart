import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/text.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/product_image.dart';
import '../../domain/entities/product.dart';
import '../providers/catalog_providers.dart';

class CatalogPage extends ConsumerWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(activeProductsProvider);
    final query = stripAccents(ref.watch(catalogSearchProvider)).toLowerCase().trim();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: TextField(
          onChanged: ref.read(catalogSearchProvider.notifier).update,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar produtos'),
        ),
      ),
      const _CategoryChips(),
      Expanded(
        child: AsyncView<List<Product>>(
          value: products,
          onRetry: () => ref.invalidate(activeProductsProvider),
          data: (all) {
            final items = query.isEmpty
                ? all
                : all.where((p) => stripAccents(p.name).toLowerCase().contains(query)).toList();
            if (items.isEmpty) {
              return EmptyState(
                icon: Icons.search_off,
                message: all.isEmpty ? 'Nenhum produto disponível ainda.' : 'Nada encontrado para essa busca.',
              );
            }
            return GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                childAspectRatio: .78,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) => ProductCard(product: items[i]),
            );
          },
        ),
      ),
    ]);
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    if (cats.isEmpty) return const SizedBox.shrink();
    final selected = ref.watch(selectedCategoryProvider);
    final notifier = ref.read(selectedCategoryProvider.notifier);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(label: const Text('Todos'), selected: selected == null, onSelected: (_) => notifier.select(null)),
          ),
          for (final c in cats)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(c.name), selected: selected == c.id, onSelected: (_) => notifier.select(c.id)),
            ),
        ],
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/loja/${p.slug}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              ProductImage(p.cover),
              if (p.isOnSale) const Positioned(top: 8, left: 8, child: _Tag('Oferta')),
              if (!p.isAvailable) const Positioned(top: 8, left: 8, child: _Tag('Esgotado')),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(p.price.format(), style: Theme.of(context).textTheme.titleMedium),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

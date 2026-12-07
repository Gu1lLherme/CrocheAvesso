import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/product_image.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';

class AdminProductsPage extends ConsumerWidget {
  const AdminProductsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Produtos')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.go('/admin/produtos/novo'),
          icon: const Icon(Icons.add),
          label: const Text('Novo produto'),
        ),
        body: AsyncView<List<Product>>(
          value: ref.watch(adminProductsProvider),
          onRetry: () => ref.invalidate(adminProductsProvider),
          data: (items) => items.isEmpty
              ? const EmptyState(icon: Icons.inventory_2_outlined, message: 'Nenhum produto cadastrado.')
              : PageBody(
                  maxWidth: 900,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final p = items[i];
                      return Card(
                        child: ListTile(
                          onTap: () => context.go('/admin/produtos/${p.id}'),
                          leading: SizedBox(width: 56, height: 56, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: ProductImage(p.cover))),
                          title: Text(p.name),
                          subtitle: Text('${p.price.format()} · ${p.trackStock ? '${p.stock} em estoque' : 'sob demanda'}'),
                          trailing: p.active ? null : const Chip(label: Text('Inativo')),
                        ),
                      );
                    },
                  ),
                ),
        ),
      );
}

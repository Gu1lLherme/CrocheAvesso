import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/input_masks.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/text.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../customization/domain/customization.dart';
import '../../../customization/presentation/customization_providers.dart';

/// Fios, cores, tamanhos e texturas disponíveis para encomendas.
class AdminOptionsPage extends ConsumerWidget {
  const AdminOptionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = ref.watch(allOptionsProvider);
    final repo = ref.read(customizationRepositoryProvider);

    return DefaultTabController(
      length: OptionType.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Personalização'),
          bottom: TabBar(tabs: [for (final t in OptionType.values) Tab(text: t.label)]),
        ),
        floatingActionButton: Builder(
          builder: (ctx) => FloatingActionButton.extended(
            onPressed: () => _edit(ctx, ref, OptionType.values[DefaultTabController.of(ctx).index]),
            icon: const Icon(Icons.add),
            label: const Text('Adicionar'),
          ),
        ),
        body: AsyncView<List<CustomizationOption>>(
          value: options,
          onRetry: () => ref.invalidate(allOptionsProvider),
          data: (all) => TabBarView(children: [
            for (final t in OptionType.values)
              Builder(builder: (_) {
                final items = all.where((o) => o.type == t).toList();
                if (items.isEmpty) return EmptyState(message: 'Nenhuma opção de ${t.label.toLowerCase()} ainda.');
                return PageBody(
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    for (final o in items)
                      Card(
                        child: SwitchListTile(
                          title: Text(o.name),
                          subtitle: Text(o.priceDelta.cents == 0 ? 'Sem acréscimo' : '+ ${o.priceDelta.format()}'),
                          secondary: o.hex == null ? null : CircleAvatar(backgroundColor: _hex(o.hex!)),
                          value: o.active,
                          onChanged: (v) => repo.setActive(o.id, v),
                        ),
                      ),
                  ]),
                );
              }),
          ]),
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, OptionType type) async {
    final name = TextEditingController();
    final hex = TextEditingController();
    final delta = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nova opção · ${type.label}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Nome')),
          if (type == OptionType.color) ...[
            const SizedBox(height: 12),
            TextField(controller: hex, decoration: const InputDecoration(labelText: 'Cor (#RRGGBB)')),
          ],
          const SizedBox(height: 12),
          TextField(controller: delta, keyboardType: TextInputType.number, inputFormatters: Masks.money, decoration: const InputDecoration(labelText: 'Acréscimo (R\$, opcional)', hintText: '0,00')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty || !context.mounted) return;
    final r = await ref.read(customizationRepositoryProvider).save(CustomizationOption(
          id: '',
          type: type,
          name: name.text.trim(),
          hex: hex.text.trim().isEmpty ? null : hex.text.trim(),
          priceDelta: Money(parseCents(delta.text) ?? 0),
        ));
    if (context.mounted) r.when(success: (_) {}, failure: (f) => showFailure(context, f));
  }
}

Color _hex(String hex) {
  final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return v == null ? Colors.grey : Color(0xFF000000 | v);
}

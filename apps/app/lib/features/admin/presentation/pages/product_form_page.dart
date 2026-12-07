import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/utils/text.dart';
import '../../../../core/utils/input_masks.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/image_picker_grid.dart';
import '../../../../shared/widgets/product_image.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/domain/repositories/product_repository.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';

/// Criar (id == null) ou editar produto.
class ProductFormPage extends ConsumerWidget {
  const ProductFormPage({super.key, this.productId});
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (productId == null) return const _ProductForm(product: null);
    return Scaffold(
      appBar: AppBar(title: const Text('Editar produto')),
      body: AsyncView<Product>(
        value: ref.watch(adminProductProvider(productId!)),
        data: (p) => _ProductForm(product: p),
      ),
    );
  }
}

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({required this.product});
  final Product? product;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  final _form = GlobalKey<FormState>();
  late final Product? p = widget.product;
  late final _name = TextEditingController(text: p?.name);
  late final _description = TextEditingController(text: p?.description);
  late final _price = TextEditingController(text: p == null ? '' : formatCentsInput(p!.price.cents));
  late final _compareAt = TextEditingController(text: p?.compareAt == null ? '' : formatCentsInput(p!.compareAt!.cents));
  late final _stock = TextEditingController(text: '${p?.stock ?? 0}');
  late final _lead = TextEditingController(text: '${p?.leadTimeDays ?? 0}');
  String? _categoryId;
  late bool _trackStock = p?.trackStock ?? true;
  late bool _customizable = p?.customizable ?? false;
  late bool _featured = p?.featured ?? false;
  late bool _active = p?.active ?? true;
  late final List<String> _images = [...?p?.images];
  List<NewImage> _newImages = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _categoryId = p?.categoryId.isEmpty ?? true ? null : p!.categoryId;
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _compareAt, _stock, _lead]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final compare = parseCents(_compareAt.text);
    final product = Product(
      id: p?.id ?? '',
      name: _name.text.trim(),
      slug: slugify(_name.text),
      description: _description.text.trim(),
      categoryId: _categoryId ?? '',
      price: Money(parseCents(_price.text)!),
      compareAt: compare == null ? null : Money(compare),
      images: _images,
      trackStock: _trackStock,
      stock: _trackStock ? int.parse(_stock.text) : 0,
      customizable: _customizable,
      featured: _featured,
      active: _active,
      leadTimeDays: int.tryParse(_lead.text) ?? 0,
    );
    final r = await ref.read(productRepositoryProvider).save(product, newImages: _newImages);
    if (!mounted) return;
    setState(() => _busy = false);
    r.when(
      success: (_) {
        showMessage(context, 'Produto salvo.');
        context.go('/admin/produtos');
      },
      failure: (f) => showFailure(context, f),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final form = PageBody(
      child: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _name, inputFormatters: [LengthLimitingTextInputFormatter(80)], decoration: const InputDecoration(labelText: 'Nome'), validator: (v) => Validators.minLength(v, 3)),
          const SizedBox(height: 12),
          TextFormField(controller: _description, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Descrição', alignLabelWithHint: true)),
          const SizedBox(height: 12),
          if (cats.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: cats.any((c) => c.id == _categoryId) ? _categoryId : null,
              decoration: const InputDecoration(labelText: 'Categoria'),
              items: [for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name))],
              onChanged: (v) => setState(() => _categoryId = v),
            ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: Masks.money,
                decoration: const InputDecoration(labelText: 'Preço (R\$)', hintText: '0,00'),
                validator: (v) => (parseCents(v ?? '') ?? 0) > 0 ? null : 'Informe o preço',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _compareAt,
                keyboardType: TextInputType.number,
                inputFormatters: Masks.money,
                decoration: const InputDecoration(labelText: 'Preço "de" (opcional)', hintText: '0,00'),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Controlar estoque'), subtitle: const Text('Desligue para peças feitas sob demanda'), value: _trackStock, onChanged: (v) => setState(() => _trackStock = v)),
          if (_trackStock)
            TextFormField(controller: _stock, keyboardType: TextInputType.number, inputFormatters: Masks.integer(maxLength: 6), decoration: const InputDecoration(labelText: 'Estoque'), validator: (v) => Validators.positiveInt(v, max: 999999, msg: 'Número inteiro ≥ 0'))
          else
            TextFormField(controller: _lead, keyboardType: TextInputType.number, inputFormatters: Masks.integer(maxLength: 3), decoration: const InputDecoration(labelText: 'Prazo de produção (dias)')),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Aceita personalização'), value: _customizable, onChanged: (v) => setState(() => _customizable = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Destaque na loja'), value: _featured, onChanged: (v) => setState(() => _featured = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Ativo (visível na loja)'), value: _active, onChanged: (v) => setState(() => _active = v)),
          const SizedBox(height: 8),
          Text('Imagens (a primeira é a capa)', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          if (_images.isNotEmpty)
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Stack(children: [
                  AspectRatio(aspectRatio: 1, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: ProductImage(_images[i]))),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton.filled(iconSize: 14, visualDensity: VisualDensity.compact, tooltip: 'Remover', onPressed: () => setState(() => _images.removeAt(i)), icon: const Icon(Icons.close)),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          ImagePickerGrid(images: _newImages, max: 8, onChanged: (l) => setState(() => _newImages = l)),
          const SizedBox(height: 24),
          FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Salvando…' : 'Salvar produto')),
        ]),
      ),
    );

    // Quando editando, a Scaffold vem de ProductFormPage; ao criar, montamos aqui.
    return p == null ? Scaffold(appBar: AppBar(title: const Text('Novo produto')), body: form) : form;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/image_picker_grid.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../catalog/domain/repositories/product_repository.dart';
import '../../../customization/domain/customization.dart';
import '../../../customization/presentation/customization_providers.dart';
import '../../domain/entities/custom_request.dart';
import '../providers/custom_request_providers.dart';

const pieceTypes = ['Amigurumi', 'Tapete', 'Almofada', 'Cesto', 'Vestuário', 'Outro'];

class NewRequestPage extends ConsumerStatefulWidget {
  const NewRequestPage({super.key, this.baseProductSlug});

  /// Produto de origem quando veio de "Personalizar este produto".
  final String? baseProductSlug;

  @override
  ConsumerState<NewRequestPage> createState() => _NewRequestPageState();
}

class _NewRequestPageState extends ConsumerState<NewRequestPage> {
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _size = TextEditingController();
  final _budget = TextEditingController();
  String? _piece;
  String? _yarn;
  String? _texture;
  final _colors = <String>{};
  DateTime? _date;
  List<NewImage> _images = [];
  bool _busy = false;

  @override
  void dispose() {
    _description.dispose();
    _size.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _busy = true);

    final base = widget.baseProductSlug == null ? '' : '[Baseado no produto: ${widget.baseProductSlug}]\n';
    final r = await ref.read(customRequestRepositoryProvider).submit(
          uid: user.uid,
          contactName: user.displayName ?? '',
          contactEmail: user.email,
          images: _images,
          spec: CustomSpec(
            pieceType: _piece!,
            description: '$base${_description.text.trim()}',
            yarn: _yarn,
            colors: _colors.toList(),
            size: _size.text.trim().isEmpty ? null : _size.text.trim(),
            texture: _texture,
            desiredDate: _date,
            budget: _budget.text.trim().isEmpty ? null : _budget.text.trim(),
          ),
        );
    if (!mounted) return;
    setState(() => _busy = false);
    r.when(
      success: (id) {
        showMessage(context, 'Encomenda enviada! Vamos analisar e responder com um orçamento.');
        context.go('/conta/encomendas/$id');
      },
      failure: (f) => showFailure(context, f),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(activeOptionsProvider).value ?? const <CustomizationOption>[];
    List<CustomizationOption> of(OptionType t) => options.where((o) => o.type == t).toList();
    final yarns = of(OptionType.yarn), colors = of(OptionType.color), textures = of(OptionType.texture), sizes = of(OptionType.size);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Nova encomenda')),
      body: PageBody(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('Conte como você imagina a peça. Respondemos com orçamento e prazo.', style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _piece,
              decoration: const InputDecoration(labelText: 'Tipo de peça'),
              items: [for (final p in pieceTypes) DropdownMenuItem(value: p, child: Text(p))],
              onChanged: (v) => setState(() => _piece = v),
              validator: (v) => v == null ? 'Escolha o tipo de peça' : null,
            ),
            const SizedBox(height: 16),
            if (yarns.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _yarn,
                decoration: const InputDecoration(labelText: 'Fio'),
                items: [for (final y in yarns) DropdownMenuItem(value: y.name, child: Text(y.name))],
                onChanged: (v) => setState(() => _yarn = v),
              ),
            if (colors.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Cores', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final c in colors)
                  FilterChip(
                    avatar: c.hex == null ? null : CircleAvatar(backgroundColor: _hex(c.hex!)),
                    label: Text(c.name),
                    selected: _colors.contains(c.name),
                    onSelected: (v) => setState(() => v ? _colors.add(c.name) : _colors.remove(c.name)),
                  ),
              ]),
            ],
            if (textures.isNotEmpty) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _texture,
                decoration: const InputDecoration(labelText: 'Textura / ponto'),
                items: [for (final t in textures) DropdownMenuItem(value: t.name, child: Text(t.name))],
                onChanged: (v) => setState(() => _texture = v),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _size,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              decoration: InputDecoration(
                labelText: 'Tamanho',
                helperText: sizes.isEmpty ? 'Ex.: 60 x 40 cm' : 'Ex.: ${sizes.first.name} ou medidas em cm',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              inputFormatters: [LengthLimitingTextInputFormatter(2000)],
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(labelText: 'Descreva sua ideia', alignLabelWithHint: true),
              validator: (v) => Validators.minLength(v, 10, 'Conte um pouco mais (mínimo 10 caracteres)'),
            ),
            const SizedBox(height: 16),
            Text('Fotos de referência (até 5)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            ImagePickerGrid(images: _images, onChanged: (l) => setState(() => _images = l)),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(_date == null ? 'Prazo desejado (opcional)' : DateFormat('dd/MM/yyyy').format(_date!)),
              trailing: _date == null ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _date = null)),
              onTap: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  firstDate: now.add(const Duration(days: 7)),
                  lastDate: now.add(const Duration(days: 365)),
                  initialDate: now.add(const Duration(days: 30)),
                );
                if (d != null) setState(() => _date = d);
              },
            ),
            TextFormField(controller: _budget, inputFormatters: [LengthLimitingTextInputFormatter(60)], decoration: const InputDecoration(labelText: 'Faixa de orçamento (opcional)', helperText: 'Ex.: até R\$ 200')),
            const SizedBox(height: 24),
            FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Enviando…' : 'Enviar encomenda')),
          ]),
        ),
      ),
    );
  }
}

Color _hex(String hex) {
  final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return v == null ? Colors.grey : Color(0xFF000000 | v);
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/result.dart';
import '../../../../core/utils/input_masks.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../address/presentation/cep_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../cart/presentation/providers/cart_controller.dart';
import '../../../orders/presentation/providers/order_providers.dart';
import '../../domain/checkout_request.dart';
import '../providers/checkout_providers.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: ref.read(currentUserProvider)?.displayName ?? '');
  final _phone = TextEditingController();
  final _cpf = TextEditingController();
  final _zip = TextEditingController();
  final _street = TextEditingController();
  final _number = TextEditingController();
  final _complement = TextEditingController();
  final _district = TextEditingController();
  final _city = TextEditingController();
  final _uf = TextEditingController();

  final _numberFocus = FocusNode();

  ShippingMethod _method = ShippingMethod.delivery;
  bool _busy = false;

  // Busca de endereço pelo CEP: os demais campos aparecem depois da busca (com sucesso ou não).
  bool _addressUnlocked = false;
  bool _cepLoading = false;
  String? _cepError;
  String? _cepLooked;

  @override
  void dispose() {
    for (final c in [_name, _phone, _cpf, _zip, _street, _number, _complement, _district, _city, _uf]) {
      c.dispose();
    }
    _numberFocus.dispose();
    super.dispose();
  }

  Future<void> _onZipChanged(String value) async {
    final cep = digitsOnly(value);
    if (cep.length < 8) {
      if (_cepError != null) setState(() => _cepError = null);
      _cepLooked = null;
      return;
    }
    if (cep == _cepLooked) return;
    _cepLooked = cep;
    setState(() {
      _cepLoading = true;
      _cepError = null;
    });
    final r = await ref.read(cepLookupProvider).lookup(cep);
    if (!mounted || digitsOnly(_zip.text) != cep) return; // a pessoa já mudou o CEP
    setState(() {
      _cepLoading = false;
      _addressUnlocked = true; // mesmo sem achar, libera o preenchimento manual
      switch (r) {
        case Success(:final value):
          if (value.street.isNotEmpty) _street.text = value.street;
          if (value.district.isNotEmpty) _district.text = value.district;
          if (value.city.isNotEmpty) _city.text = value.city;
          if (value.uf.isNotEmpty) _uf.text = value.uf;
        case Err(:final failure):
          _cepError = failure.message;
      }
    });
    if (r is Success && _street.text.isNotEmpty) _numberFocus.requestFocus();
  }

  Future<void> _pay(ShippingConfig config) async {
    if (!_form.currentState!.validate()) return;
    final items = ref.read(cartProvider);
    final subtotal = ref.read(cartSubtotalProvider);
    if (_method == ShippingMethod.delivery && config.rateFor(_uf.text, subtotal) == null) {
      showMessage(context, 'Ainda não entregamos nessa região. Escolha retirada ou fale conosco.');
      return;
    }

    setState(() => _busy = true);
    final repo = ref.read(orderRepositoryProvider);
    final created = await repo.createOrder(
      CheckoutRequest(
        items: [for (final c in items) (productId: c.product.id, qty: c.qty)],
        method: _method,
        payerName: _name.text.trim(),
        payerPhone: digitsOnly(_phone.text),
        cpf: digitsOnly(_cpf.text),
        address: _method == ShippingMethod.pickup
            ? null
            : ShippingAddress(
                recipient: _name.text.trim(),
                zip: digitsOnly(_zip.text),
                street: _street.text.trim(),
                number: _number.text.trim(),
                complement: _complement.text.trim(),
                district: _district.text.trim(),
                city: _city.text.trim(),
                state: _uf.text.trim().toUpperCase(),
              ),
      ),
    );
    if (!mounted) return;

    switch (created) {
      case Err(:final failure):
        setState(() => _busy = false);
        showFailure(context, failure);
      case Success(:final value):
        ref.read(cartProvider.notifier).clear();
        // Se o Pix falhar, a tela de pagamento oferece "Gerar Pix" de novo.
        await repo.createPixPayment(value);
        if (mounted) context.go('/checkout/pix/$value');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(cartProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final config = ref.watch(shippingConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Finalizar compra')),
      body: items.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              message: 'Seu carrinho está vazio.',
              action: FilledButton(onPressed: () => context.go('/loja'), child: const Text('Ver a loja')),
            )
          : AsyncView<ShippingConfig>(
              value: config,
              onRetry: () => ref.invalidate(shippingConfigProvider),
              data: (cfg) => _buildForm(context, cfg, subtotal, items.length),
            ),
    );
  }

  Widget _buildForm(BuildContext context, ShippingConfig cfg, Money subtotal, int itemCount) {
    final canDeliver = cfg.deliveryEnabled;
    final canPickup = cfg.pickupEnabled;
    if (_method == ShippingMethod.delivery && !canDeliver && canPickup) _method = ShippingMethod.pickup;

    final delivery = _method == ShippingMethod.delivery;
    final rate = delivery ? cfg.rateFor(_uf.text, subtotal) : null;
    final shipping = rate?.price ?? const Money.zero();
    final theme = Theme.of(context);

    return PageBody(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Seus dados', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Nome completo'),
              validator: Validators.fullName,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: Masks.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: const InputDecoration(labelText: 'Telefone com DDD', hintText: '(79) 99999-9999'),
              validator: Validators.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cpf,
              keyboardType: TextInputType.number,
              inputFormatters: Masks.cpf,
              decoration: const InputDecoration(
                labelText: 'CPF',
                hintText: '000.000.000-00',
                helperText: 'Exigido pelo Mercado Pago para o Pix',
              ),
              validator: Validators.cpf,
            ),
            const SizedBox(height: 24),
            Text('Entrega', style: theme.textTheme.titleLarge),
            RadioGroup<ShippingMethod>(
              groupValue: _method,
              onChanged: (v) => setState(() => _method = v ?? _method),
              child: Column(
                children: [
                  if (canDeliver)
                    const RadioListTile<ShippingMethod>(value: ShippingMethod.delivery, title: Text('Receber em casa')),
                  if (canPickup)
                    RadioListTile<ShippingMethod>(
                      value: ShippingMethod.pickup,
                      title: const Text('Retirar no ateliê'),
                      subtitle: cfg.pickupAddress == null ? null : Text(cfg.pickupAddress!),
                    ),
                ],
              ),
            ),
            if (!canDeliver && !canPickup) const Text('Nenhuma forma de entrega configurada. Fale com a loja.'),
            if (delivery) ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: _zip,
                keyboardType: TextInputType.number,
                inputFormatters: Masks.cep,
                autofillHints: const [AutofillHints.postalCode],
                decoration: InputDecoration(
                  labelText: 'CEP',
                  hintText: '00000-000',
                  helperText: _addressUnlocked ? null : 'Digite o CEP: preenchemos o endereço para você.',
                  errorText: _cepError,
                  suffixIcon: _cepLoading
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : null,
                ),
                validator: Validators.zip,
                onChanged: _onZipChanged,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => launchUrl(Uri.parse('https://buscacepinter.correios.com.br/app/endereco/index.php')),
                  child: const Text('Não sei meu CEP'),
                ),
              ),
              if (_addressUnlocked) ...[
                TextFormField(
                  controller: _street,
                  decoration: const InputDecoration(labelText: 'Rua'),
                  validator: Validators.required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _number,
                        focusNode: _numberFocus,
                        inputFormatters: [LengthLimitingTextInputFormatter(10)],
                        decoration: const InputDecoration(labelText: 'Número'),
                        validator: Validators.required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _complement,
                        decoration: const InputDecoration(labelText: 'Complemento'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _district,
                  decoration: const InputDecoration(labelText: 'Bairro'),
                  validator: Validators.required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _city,
                        decoration: const InputDecoration(labelText: 'Cidade'),
                        validator: Validators.required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _uf,
                        inputFormatters: Masks.uf,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(labelText: 'UF', counterText: ''),
                        validator: Validators.uf,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 24),
            Text('Pagamento', style: theme.textTheme.titleLarge),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.pix),
              title: Text('Pix'),
              subtitle: Text('QR Code e código copia-e-cola. Confirmação na hora.'),
              trailing: Icon(Icons.check_circle),
            ),
            const ListTile(
              enabled: false,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.credit_card),
              title: Text('Cartão de crédito'),
              subtitle: Text('Em breve'),
            ),
            const Divider(height: 32),
            _Line('Subtotal ($itemCount ${itemCount == 1 ? 'item' : 'itens'})', subtotal.format()),
            _Line(
              'Frete',
              !delivery
                  ? 'Grátis (retirada)'
                  : rate == null
                  ? 'Informe a UF'
                  : '${shipping.cents == 0 ? 'Grátis' : shipping.format()} · ${rate.days} dias',
            ),
            const SizedBox(height: 4),
            _Line('Total', (subtotal + shipping).format(), bold: true),
            const Text('O valor final é confirmado pelo servidor ao criar o pedido.', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy || (!canDeliver && !canPickup) ? null : () => _pay(cfg),
              icon: const Icon(Icons.pix),
              label: Text(_busy ? 'Criando pedido…' : 'Pagar com Pix'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false});
  final String label, value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold ? Theme.of(context).textTheme.titleLarge : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}

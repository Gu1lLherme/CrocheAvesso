import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/input_masks.dart';
import '../../../core/utils/text.dart';
import '../../../shared/status_ui.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/product_image.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../domain/entities/custom_request.dart';
import '../domain/entities/custom_request_status.dart';
import 'providers/custom_request_providers.dart';

/// Detalhe da encomenda: especificação, orçamento, ações e chat. Serve cliente e painel.
class RequestDetailView extends ConsumerStatefulWidget {
  const RequestDetailView({super.key, required this.request, this.backoffice = false});
  final CustomRequest request;
  final bool backoffice;

  @override
  ConsumerState<RequestDetailView> createState() => _RequestDetailViewState();
}

class _RequestDetailViewState extends ConsumerState<RequestDetailView> {
  final _msg = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _run(Future<dynamic> Function() op, {String ok = 'Atualizado.'}) async {
    setState(() => _busy = true);
    final r = await op();
    if (!mounted) return;
    setState(() => _busy = false);
    r.when(success: (_) => showMessage(context, ok), failure: (f) => showFailure(context, f));
  }

  Future<void> _send() async {
    final text = _msg.text.trim();
    final user = ref.read(currentUserProvider);
    if (text.isEmpty || user == null) return;
    _msg.clear();
    final role = widget.backoffice ? user.role.name : 'customer';
    final r = await ref
        .read(customRequestRepositoryProvider)
        .sendMessage(requestId: widget.request.id, uid: user.uid, role: role, text: text);
    if (mounted) r.when(success: (_) {}, failure: (f) => showFailure(context, f));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final s = r.spec;
    final theme = Theme.of(context);
    final repo = ref.read(customRequestRepositoryProvider);
    final messages = ref.watch(messagesProvider(r.id)).value ?? const <ChatMessage>[];
    final me = ref.watch(currentUserProvider)?.uid;
    final fmt = DateFormat('dd/MM/yyyy');

    return PageBody(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: Text(s.pieceType, style: theme.textTheme.headlineSmall)),
          StatusChip(r.status.style),
        ]),
        if (r.createdAt != null) Text('Enviada em ${fmt.format(r.createdAt!)}${widget.backoffice ? ' por ${r.contactName}' : ''}'),
        const SizedBox(height: 16),
        _Spec('Fio', s.yarn),
        _Spec('Cores', s.colors.isEmpty ? null : s.colors.join(', ')),
        _Spec('Tamanho', s.size),
        _Spec('Textura', s.texture),
        _Spec('Prazo desejado', s.desiredDate == null ? null : fmt.format(s.desiredDate!)),
        _Spec('Orçamento esperado', s.budget),
        const SizedBox(height: 8),
        Text(s.description),
        if (s.referenceImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: s.referenceImages.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(borderRadius: BorderRadius.circular(8), child: ProductImage(s.referenceImages[i])),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (r.quote != null) _QuoteCard(request: r, backoffice: widget.backoffice, busy: _busy, onAccept: () => _run(() => repo.acceptQuote(r.id, termsVersion: termsVersion), ok: 'Orçamento aceito! Vamos gerar o pagamento do sinal.'), onDecline: () => _run(() => repo.declineQuote(r.id))),
        if (r.orderId != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FilledButton.tonal(
              onPressed: () => context.go(widget.backoffice ? '/admin/pedidos/${r.orderId}' : '/conta/pedidos/${r.orderId}'),
              child: const Text('Ver pedido e pagamentos'),
            ),
          ),
        if (widget.backoffice) ...[
          const Divider(height: 32),
          if (r.status == CustomRequestStatus.newRequest || r.status == CustomRequestStatus.inReview || r.status == CustomRequestStatus.quoted)
            QuoteForm(requestId: r.id, busy: _busy, onSubmit: (v) => _run(() => repo.sendQuote(r.id, amountCents: v.amountCents, depositPercent: v.deposit, estimatedDays: v.days, validityDays: v.validity, notes: v.notes), ok: 'Orçamento enviado.')),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final next in r.status.nextStatuses.where((n) => n != CustomRequestStatus.quoted && n != CustomRequestStatus.accepted && n != CustomRequestStatus.expired && n != CustomRequestStatus.declinedByCustomer))
              FilledButton.tonal(onPressed: _busy ? null : () => _run(() => repo.updateStatus(r.id, next)), child: Text('→ ${next.label}')),
          ]),
        ],
        const Divider(height: 32),
        Text('Conversa', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (messages.isEmpty) const Text('Nenhuma mensagem ainda. Tire dúvidas e combine detalhes por aqui.'),
        for (final m in messages)
          Align(
            alignment: m.authorUid == me ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              constraints: const BoxConstraints(maxWidth: 420),
              decoration: BoxDecoration(
                color: m.authorUid == me ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (m.fromShop && m.authorUid != me) const Text('Avesso', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                Text(m.text),
              ]),
            ),
          ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(controller: _msg, maxLength: 1000, buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null, decoration: const InputDecoration(hintText: 'Escreva uma mensagem'), onSubmitted: (_) => _send())),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _send, tooltip: 'Enviar', icon: const Icon(Icons.send)),
        ]),
      ]),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.label, this.value);
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => value == null || value!.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 150, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
            Expanded(child: Text(value!)),
          ]),
        );
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.request, required this.backoffice, required this.busy, required this.onAccept, required this.onDecline});
  final CustomRequest request;
  final bool backoffice, busy;
  final VoidCallback onAccept, onDecline;

  @override
  Widget build(BuildContext context) {
    final q = request.quote!;
    final theme = Theme.of(context);
    final open = request.status == CustomRequestStatus.quoted;
    return Card(
      color: theme.colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Orçamento', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(q.amount.format(), style: theme.textTheme.headlineMedium),
          Text('Sinal de ${q.depositPercent}% (${q.deposit.format()}) para iniciar a produção; saldo antes do envio.'),
          Text('Prazo estimado: ${q.estimatedDays} dias após o sinal.'),
          if (q.validUntil != null) Text('Válido até ${DateFormat('dd/MM/yyyy').format(q.validUntil!)}.'),
          if (q.notes != null) ...[const SizedBox(height: 8), Text(q.notes!)],
          if (open && !backoffice) ...[
            const SizedBox(height: 12),
            const Text('Ao aceitar, você concorda com os termos de peças personalizadas.', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: FilledButton(onPressed: busy ? null : onAccept, child: const Text('Aceitar'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: busy ? null : onDecline, child: const Text('Recusar'))),
            ]),
          ],
        ]),
      ),
    );
  }
}

typedef QuoteValues = ({int amountCents, int deposit, int days, int validity, String? notes});

/// Formulário de orçamento do painel.
class QuoteForm extends StatefulWidget {
  const QuoteForm({super.key, required this.requestId, required this.busy, required this.onSubmit});
  final String requestId;
  final bool busy;
  final ValueChanged<QuoteValues> onSubmit;

  @override
  State<QuoteForm> createState() => _QuoteFormState();
}

class _QuoteFormState extends State<QuoteForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _deposit = TextEditingController(text: '50');
  final _days = TextEditingController();
  final _validity = TextEditingController(text: '7');
  final _notes = TextEditingController();

  @override
  void dispose() {
    for (final c in [_amount, _deposit, _days, _validity, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _int(String? v, int min, int max) {
    final n = int.tryParse(v ?? '');
    return (n == null || n < min || n > max) ? 'Entre $min e $max' : null;
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    widget.onSubmit((
      amountCents: parseCents(_amount.text)!,
      deposit: int.parse(_deposit.text),
      days: int.parse(_days.text),
      validity: int.parse(_validity.text),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Enviar orçamento', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextFormField(
            controller: _amount,
            keyboardType: TextInputType.number,
            inputFormatters: Masks.money,
            decoration: const InputDecoration(labelText: 'Valor total (R\$)', hintText: '0,00'),
            validator: (v) => (parseCents(v ?? '') ?? 0) > 0 ? null : 'Informe o valor',
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextFormField(controller: _deposit, keyboardType: TextInputType.number, inputFormatters: Masks.integer(maxLength: 3), decoration: const InputDecoration(labelText: 'Sinal (%)'), validator: (v) => _int(v, 10, 100))),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(controller: _days, keyboardType: TextInputType.number, inputFormatters: Masks.integer(maxLength: 3), decoration: const InputDecoration(labelText: 'Prazo (dias)'), validator: (v) => _int(v, 1, 365))),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(controller: _validity, keyboardType: TextInputType.number, inputFormatters: Masks.integer(maxLength: 2), decoration: const InputDecoration(labelText: 'Validade (dias)'), validator: (v) => _int(v, 1, 60))),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Observações (opcional)')),
          const SizedBox(height: 12),
          FilledButton(onPressed: widget.busy ? null : _submit, child: const Text('Enviar orçamento')),
        ]),
      );
}

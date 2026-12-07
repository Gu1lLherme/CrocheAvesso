import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../../domain/entities/custom_request.dart';
import '../providers/custom_request_providers.dart';
import '../widgets_request_detail.dart';

class RequestDetailPage extends ConsumerWidget {
  const RequestDetailPage({super.key, required this.requestId, this.backoffice = false});
  final String requestId;
  final bool backoffice;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => context.go(backoffice ? '/admin/encomendas' : '/conta/encomendas')),
          title: const Text('Encomenda'),
        ),
        body: AsyncView<CustomRequest?>(
          value: ref.watch(requestProvider(requestId)),
          data: (r) => r == null
              ? const ErrorState(message: 'Encomenda não encontrada.')
              : RequestDetailView(request: r, backoffice: backoffice),
        ),
      );
}

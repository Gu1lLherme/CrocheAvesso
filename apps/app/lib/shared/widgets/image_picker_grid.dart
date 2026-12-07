import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../features/catalog/domain/repositories/product_repository.dart';
import 'async_view.dart';

/// Seleciona imagens do dispositivo (até [max], 5 MB cada, conforme storage.rules).
class ImagePickerGrid extends StatelessWidget {
  const ImagePickerGrid({super.key, required this.images, required this.onChanged, this.max = 5});
  final List<NewImage> images;
  final ValueChanged<List<NewImage>> onChanged;
  final int max;

  static const maxBytes = 5 * 1024 * 1024;

  Future<void> _pick(BuildContext context) async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 85, maxWidth: 1800);
    final next = [...images];
    var rejected = false;
    for (final f in files) {
      if (next.length >= max) break;
      final bytes = await f.readAsBytes();
      if (bytes.length >= maxBytes) {
        rejected = true;
        continue;
      }
      next.add(NewImage(name: f.name, bytes: bytes, contentType: f.mimeType ?? 'image/jpeg'));
    }
    onChanged(next);
    if (rejected && context.mounted) showMessage(context, 'Algumas imagens passam de 5 MB e foram ignoradas.');
  }

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < images.length; i++)
          Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(Uint8List.fromList(images[i].bytes), width: 88, height: 88, fit: BoxFit.cover),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton.filled(
                iconSize: 14,
                visualDensity: VisualDensity.compact,
                tooltip: 'Remover',
                onPressed: () => onChanged([...images]..removeAt(i)),
                icon: const Icon(Icons.close),
              ),
            ),
          ]),
        if (images.length < max)
          OutlinedButton.icon(
            onPressed: () => _pick(context),
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Adicionar fotos'),
          ),
      ]);
}

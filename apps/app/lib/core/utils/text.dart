/// Remove acentos comuns do português.
String stripAccents(String s) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
  const to = 'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = from.indexOf(c);
    b.write(i >= 0 ? to[i] : c);
  }
  return b.toString();
}

String slugify(String s) => stripAccents(s)
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// Prefixos de cada palavra do nome (busca simples por prefixo no Firestore).
List<String> searchTokens(String name) {
  final tokens = <String>{};
  for (final w in stripAccents(name).toLowerCase().split(RegExp(r'\s+'))) {
    for (var i = 1; i <= w.length && i <= 12; i++) {
      tokens.add(w.substring(0, i));
    }
  }
  return tokens.toList();
}

/// Converte "R$ 1.234,56" / "12,5" em centavos. `null` se inválido.
int? parseCents(String input) {
  final cleaned = input.replaceAll(RegExp(r'[^0-9,.]'), '');
  if (cleaned.isEmpty) return null;
  final normalized = cleaned.contains(',')
      ? cleaned.replaceAll('.', '').replaceAll(',', '.')
      : cleaned;
  final v = double.tryParse(normalized);
  return v == null ? null : (v * 100).round();
}

/// Validadores de formulário (retornam mensagem de erro ou null).
abstract final class Validators {
  static String? required(String? v, [String msg = 'Campo obrigatório']) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  static String? minLength(String? v, int n, [String? msg]) =>
      (v == null || v.trim().length < n) ? (msg ?? 'Mínimo de $n caracteres') : null;

  static String? cpf(String? v) => isValidCpf(v ?? '') ? null : 'CPF inválido';

  static String? phone(String? v) {
    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
    return (d.length == 10 || d.length == 11) ? null : 'Telefone com DDD';
  }

  static String? zip(String? v) =>
      (v ?? '').replaceAll(RegExp(r'\D'), '').length == 8 ? null : 'CEP com 8 dígitos';

  static String? uf(String? v) => RegExp(r'^[A-Za-z]{2}$').hasMatch((v ?? '').trim()) ? null : 'UF';
}

bool isValidCpf(String input) {
  final d = input.replaceAll(RegExp(r'\D'), '');
  if (d.length != 11 || RegExp(r'^(\d)\1{10}$').hasMatch(d)) return false;
  int digit(int len) {
    var sum = 0;
    for (var i = 0; i < len; i++) {
      sum += int.parse(d[i]) * (len + 1 - i);
    }
    final r = (sum * 10) % 11;
    return r == 10 ? 0 : r;
  }

  return digit(9) == int.parse(d[9]) && digit(10) == int.parse(d[10]);
}

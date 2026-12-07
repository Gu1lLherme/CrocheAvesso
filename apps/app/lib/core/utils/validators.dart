/// Validadores de formulário (retornam mensagem de erro ou null).
abstract final class Validators {
  static String? required(String? v, [String msg = 'Campo obrigatório']) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  static String? minLength(String? v, int n, [String? msg]) =>
      (v == null || v.trim().length < n) ? (msg ?? 'Mínimo de $n caracteres') : null;

  /// Nome e sobrenome, só letras (com acentos), espaço, apóstrofo e hífen.
  static String? fullName(String? v) {
    final s = (v ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return 'Informe seu nome';
    if (!RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ' -]+$").hasMatch(s)) return 'Use apenas letras';
    final parts = s.split(' ').where((p) => p.length >= 2).toList();
    return parts.length >= 2 ? null : 'Informe nome e sobrenome';
  }

  static String? email(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Informe seu e-mail';
    final ok = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$').hasMatch(s);
    return (ok && s.length <= 254) ? null : 'E-mail inválido';
  }

  /// Cadastro: 8+ caracteres, com letra e número.
  static String? newPassword(String? v) {
    final s = v ?? '';
    if (s.length < 8) return 'Use pelo menos 8 caracteres';
    if (!RegExp(r'[A-Za-z]').hasMatch(s) || !RegExp(r'\d').hasMatch(s)) return 'Misture letras e números';
    return null;
  }

  static String? cpf(String? v) => isValidCpf(v ?? '') ? null : 'CPF inválido';

  /// Telefone brasileiro com DDD: celular (11 dígitos, 9 após o DDD) ou fixo (10).
  static String? phone(String? v) {
    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty) return 'Informe o telefone com DDD';
    return isValidBrPhone(d) ? null : 'Telefone inválido. Ex.: (79) 99999-9999';
  }

  static String? zip(String? v) {
    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
    return (d.length == 8 && d != '00000000') ? null : 'CEP inválido';
  }

  static String? uf(String? v) => _ufs.contains((v ?? '').trim().toUpperCase()) ? null : 'UF inválida';

  static String? positiveInt(String? v, {int max = 100000, String msg = 'Informe um número'}) {
    final n = int.tryParse((v ?? '').trim());
    return (n != null && n >= 0 && n <= max) ? null : msg;
  }

  static String? percent(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return (n != null && n >= 1 && n <= 100) ? null : 'Use de 1 a 100';
  }
}

const _ufs = {
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA',
  'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO',
};

/// DDDs válidos no Brasil.
const _ddds = {
  11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 27, 28, 31, 32, 33, 34, 35, 37, 38, 41, 42, 43,
  44, 45, 46, 47, 48, 49, 51, 53, 54, 55, 61, 62, 63, 64, 65, 66, 67, 68, 69, 71, 73, 74, 75, 77,
  79, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92, 93, 94, 95, 96, 97, 98, 99,
};

/// [digits] só com números: DDD válido + 8 dígitos (fixo, não começa com 0/1) ou 9 + 8 dígitos (celular).
bool isValidBrPhone(String digits) {
  if (digits.length != 10 && digits.length != 11) return false;
  if (!_ddds.contains(int.parse(digits.substring(0, 2)))) return false;
  if (RegExp(r'^(\d)\1+$').hasMatch(digits.substring(2))) return false; // 99999-9999 repetido
  if (digits.length == 11) return digits[2] == '9';
  return RegExp(r'[2-5]').hasMatch(digits[2]); // fixo começa com 2 a 5 (6 a 9 são celulares antigos)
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

import 'package:flutter/services.dart';

/// Máscaras de entrada (aplicadas enquanto a pessoa digita). O valor do campo fica formatado,
/// use [digitsOnly] para obter só os números antes de enviar ao servidor.
String digitsOnly(String s) => s.replaceAll(RegExp(r'\D'), '');

/// Aplica um padrão onde `#` é um dígito. Ex.: `###.###.###-##`.
class _PatternFormatter extends TextInputFormatter {
  const _PatternFormatter(this.pattern);
  final String pattern;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = digitsOnly(newValue.text);
    final out = StringBuffer();
    var di = 0;
    for (var i = 0; i < pattern.length && di < digits.length; i++) {
      if (pattern[i] == '#') {
        out.write(digits[di++]);
      } else {
        out.write(pattern[i]);
      }
    }
    final text = out.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

abstract final class Masks {
  /// 000.000.000-00
  static final cpf = <TextInputFormatter>[const _PatternFormatter('###.###.###-##')];

  /// 00000-000
  static final cep = <TextInputFormatter>[const _PatternFormatter('#####-###')];

  /// (00) 00000-0000 (celular) ou (00) 0000-0000 (fixo), conforme o número de dígitos.
  static final phone = <TextInputFormatter>[_PhoneFormatter()];

  /// Só números, com limite de tamanho (número da casa, porcentagem, estoque, prazo).
  static List<TextInputFormatter> integer({int maxLength = 9}) =>
      [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(maxLength)];

  /// UF em maiúsculas, 2 letras.
  static final uf = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(RegExp('[A-Za-z]')),
    LengthLimitingTextInputFormatter(2),
    _UpperCase(),
  ];

  /// Valor em reais digitado "da direita para a esquerda": 1 → 0,01 · 12345 → 123,45 · 1234567 → 12.345,67.
  static final money = <TextInputFormatter>[_MoneyFormatter()];

  /// E-mail sem espaços.
  static final email = <TextInputFormatter>[FilteringTextInputFormatter.deny(RegExp(r'\s'))];
}

class _PhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = digitsOnly(newValue.text);
    if (d.length > 11) d = d.substring(0, 11);
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 0) b.write('(');
      if (i == 2) b.write(') ');
      // 11 dígitos: hífen após o 7º; 10 dígitos: após o 6º.
      if (d.length > 10 ? i == 7 : i == 6) b.write('-');
      b.write(d[i]);
    }
    final text = b.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

class _MoneyFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = digitsOnly(newValue.text).replaceFirst(RegExp(r'^0+'), '');
    if (d.length > 9) d = d.substring(0, 9); // até 9.999.999,99
    if (d.isEmpty) return const TextEditingValue(text: '');
    d = d.padLeft(3, '0');
    final reais = d.substring(0, d.length - 2);
    final cents = d.substring(d.length - 2);
    final grouped = reais.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
    final text = '$grouped,$cents';
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Centavos → texto do campo de dinheiro (ex.: 123456 → "1.234,56").
String formatCentsInput(int cents) =>
    _MoneyFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: '$cents')).text;

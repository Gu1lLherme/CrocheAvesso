import 'package:avesso_croche/core/utils/text.dart';
import 'package:avesso_croche/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slugify remove acentos e símbolos', () {
    expect(slugify('Tapete Mandalá — 60cm!'), 'tapete-mandala-60cm');
  });

  test('parseCents entende formatos brasileiros', () {
    expect(parseCents('R\$ 1.234,56'), 123456);
    expect(parseCents('12,5'), 1250);
    expect(parseCents('abc'), isNull);
  });

  test('searchTokens gera prefixos sem acento', () {
    expect(searchTokens('Cesto'), containsAll(['c', 'ce', 'cest', 'cesto']));
  });

  test('CPF', () {
    expect(isValidCpf('529.982.247-25'), isTrue);
    expect(isValidCpf('111.111.111-11'), isFalse);
    expect(isValidCpf('123'), isFalse);
  });
}

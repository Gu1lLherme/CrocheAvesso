import 'package:avesso_croche/core/utils/input_masks.dart';
import 'package:avesso_croche/core/utils/validators.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

String apply(List<TextInputFormatter> f, String typed) =>
    f.fold(TextEditingValue(text: typed), (v, fm) => fm.formatEditUpdate(TextEditingValue.empty, v)).text;

void main() {
  group('máscaras', () {
    test('CPF', () {
      expect(apply(Masks.cpf, '52998224725'), '529.982.247-25');
      expect(apply(Masks.cpf, '529abc982'), '529.982');
      expect(apply(Masks.cpf, '529982247259999'), '529.982.247-25');
    });
    test('CEP', () => expect(apply(Masks.cep, '49000000'), '49000-000'));
    test('telefone celular e fixo', () {
      expect(apply(Masks.phone, '79988057317'), '(79) 98805-7317');
      expect(apply(Masks.phone, '7932211234'), '(79) 3221-1234');
      expect(apply(Masks.phone, '7'), '(7');
    });
    test('UF em maiúsculas e 2 letras', () => expect(apply(Masks.uf, 'sex'), 'SE'));
    test('dinheiro', () {
      expect(apply(Masks.money, '1'), '0,01');
      expect(apply(Masks.money, '12345'), '123,45');
      expect(apply(Masks.money, '1234567'), '12.345,67');
      expect(formatCentsInput(8900), '89,00');
    });
    test('digitsOnly', () => expect(digitsOnly('(79) 98805-7317'), '79988057317'));
  });

  group('validações', () {
    test('CPF', () {
      expect(Validators.cpf('529.982.247-25'), isNull);
      expect(Validators.cpf('111.111.111-11'), 'CPF inválido');
      expect(Validators.cpf('529.982.247-24'), 'CPF inválido');
    });
    test('telefone', () {
      expect(Validators.phone('(79) 98805-7317'), isNull);
      expect(Validators.phone('(79) 3221-1234'), isNull);
      expect(Validators.phone('(00) 98805-7317'), isNotNull, reason: 'DDD inexistente');
      expect(Validators.phone('(79) 88805-7317'), isNotNull, reason: 'celular sem o 9');
      expect(Validators.phone('(79) 99999-9999'), isNotNull, reason: 'dígitos repetidos');
      expect(Validators.phone(''), isNotNull);
    });
    test('CEP, UF e e-mail', () {
      expect(Validators.zip('49000-000'), isNull);
      expect(Validators.zip('00000-000'), isNotNull);
      expect(Validators.uf('se'), isNull);
      expect(Validators.uf('XX'), isNotNull);
      expect(Validators.email('ana@exemplo.com.br'), isNull);
      expect(Validators.email('ana@exemplo'), isNotNull);
      expect(Validators.email('ana @x.com'), isNotNull);
    });
    test('nome e senha', () {
      expect(Validators.fullName('Ana Silva'), isNull);
      expect(Validators.fullName('Ana'), isNotNull);
      expect(Validators.fullName('Ana 123'), isNotNull);
      expect(Validators.newPassword('abc12345'), isNull);
      expect(Validators.newPassword('abcdefgh'), isNotNull);
      expect(Validators.newPassword('1234567'), isNotNull);
    });
  });
}

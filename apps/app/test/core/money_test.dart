import 'package:avesso_croche/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('soma, multiplica e desconta em centavos', () {
    expect(const Money(1000) + const Money(250), const Money(1250));
    expect(const Money(1999) * 3, const Money(5997));
    expect(const Money(1999).discountPercent(10), const Money(1800));
  });
}

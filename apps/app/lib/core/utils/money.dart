import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// Dinheiro em centavos (BRL). Nunca usar `double` para valores monetários.
final class Money extends Equatable implements Comparable<Money> {
  const Money(this.cents);
  const Money.zero() : cents = 0;

  final int cents;

  Money operator +(Money o) => Money(cents + o.cents);
  Money operator -(Money o) => Money(cents - o.cents);
  bool operator >(Money o) => cents > o.cents;
  Money operator *(int qty) => Money(cents * qty);

  /// Aplica percentual inteiro (ex.: 10 → 10%), arredondando para baixo.
  Money discountPercent(int percent) => Money(cents - (cents * percent ~/ 100));

  /// Ex.: `R$ 1.234,56`
  String format() =>
      NumberFormat.currency(locale: 'pt_BR', symbol: r'R$').format(cents / 100);

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  @override
  List<Object?> get props => [cents];
}

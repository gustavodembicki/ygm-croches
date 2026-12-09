/// Valores monetários são sempre centavos (int) para não errar arredondamento.
abstract final class Dinheiro {
  static String formatar(int centavos) {
    final negativo = centavos < 0;
    final abs = centavos.abs();
    final reais = (abs ~/ 100).toString();
    final grupos = <String>[];
    for (var fim = reais.length; fim > 0; fim -= 3) {
      grupos.insert(0, reais.substring(fim - 3 < 0 ? 0 : fim - 3, fim));
    }
    final cents = (abs % 100).toString().padLeft(2, '0');
    return '${negativo ? '-R\$ ' : 'R\$ '}${grupos.join('.')},$cents';
  }

  /// Valor formatado sem o "R$ " (para preencher campos de texto).
  static String semSimbolo(int centavos) => formatar(centavos).replaceFirst('R\$ ', '');

  /// Aceita "180", "180,5", "1.234,56", "R$ 12,50" e "12.50". Retorna null se inválido.
  static int? parse(String texto) {
    var t = texto.trim();
    if (t.startsWith('R\$')) t = t.substring(2);
    t = t.trim().replaceAll(' ', '');
    if (t.isEmpty) return null;
    if (t.contains(',')) {
      t = t.replaceAll('.', '').replaceAll(',', '.');
    } else if ('.'.allMatches(t).length == 1 && t.substring(t.indexOf('.') + 1).length <= 2) {
      // "12.50": ponto decimal
    } else {
      t = t.replaceAll('.', '');
    }
    final d = _Decimal.ler(t);
    if (d == null || d.negativo) return null;
    return d.vezes(BigInt.from(100));
  }

  /// Valor de um item: quantidade x custo unitário, arredondado ao centavo.
  static int custoItem(double quantidade, int custoUnitarioCentavos) {
    final texto = quantidade.toString();
    final d = _Decimal.ler(texto.contains('e') ? quantidade.toStringAsFixed(12) : texto)!;
    return d.vezes(BigInt.from(custoUnitarioCentavos));
  }
}

/// Número decimal exato (mantissa inteira e casas decimais), como o BigDecimal do Kotlin.
class _Decimal {
  _Decimal(this.mantissa, this.escala);

  final BigInt mantissa;
  final int escala;

  bool get negativo => mantissa.isNegative;

  static final _formato = RegExp(r'^([+-]?)(\d*)(?:\.(\d*))?$');

  static _Decimal? ler(String t) {
    final m = _formato.firstMatch(t);
    if (m == null) return null;
    final inteiro = m.group(2)!, fracao = m.group(3) ?? '';
    if (inteiro.isEmpty && fracao.isEmpty) return null;
    final digitos = BigInt.parse('${inteiro.isEmpty ? '0' : inteiro}$fracao');
    return _Decimal(m.group(1) == '-' ? -digitos : digitos, fracao.length);
  }

  /// this × [fator], arredondado para inteiro (meio para longe do zero, como HALF_UP).
  int vezes(BigInt fator) {
    final total = mantissa * fator;
    final divisor = BigInt.from(10).pow(escala);
    final abs = total.abs();
    final arredondado = (abs * BigInt.two + divisor) ~/ (divisor * BigInt.two);
    return (total.isNegative ? -arredondado : arredondado).toInt();
  }
}

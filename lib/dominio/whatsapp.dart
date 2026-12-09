import 'dia.dart';
import 'dinheiro.dart';
import 'resumo.dart';

class ItemMensagem {
  const ItemMensagem(this.descricao, this.valorCentavos);
  final String descricao;
  final int valorCentavos;
}

abstract final class WhatsApp {
  /// Normaliza um telefone brasileiro para 55 + DDD + número. Null se não parecer válido.
  static String? normalizarTelefone(String telefone) {
    var d = telefone.replaceAll(RegExp(r'\D'), '');
    d = d.replaceFirst(RegExp(r'^0+'), '');
    if (d.length >= 10 && d.length <= 11) return '55$d';
    if (d.startsWith('55') && d.length >= 12 && d.length <= 13) return d;
    return null;
  }

  static String? link(String telefone, String texto) {
    final numero = normalizarTelefone(telefone);
    if (numero == null) return null;
    return 'https://wa.me/$numero?text=${Uri.encodeComponent(texto)}';
  }

  static String _primeiroNome(String cliente) => cliente.trim().split(' ').first;

  static String mensagemOrcamento({
    required String cliente,
    required String peca,
    required List<ItemMensagem> itens,
    required ResumoFinanceiro resumo,
    int? entrega,
  }) {
    final b = StringBuffer()
      ..writeln('Olá, ${_primeiroNome(cliente)}! ♡')
      ..writeln('Segue o orçamento da sua peça: *$peca*')
      ..writeln();
    if (itens.isNotEmpty) {
      b.writeln('*Materiais*');
      for (final i in itens) {
        b.writeln('• ${i.descricao}: ${Dinheiro.formatar(i.valorCentavos)}');
      }
      b
        ..writeln('Total de materiais: ${Dinheiro.formatar(resumo.materialCentavos)}')
        ..writeln();
    }
    b
      ..writeln('Mão de obra: ${Dinheiro.formatar(resumo.maoDeObraCentavos)}')
      ..writeln('*Total: ${Dinheiro.formatar(resumo.totalCentavos)}*');
    if (resumo.pagoCentavos > 0) {
      b
        ..writeln('Já pago: ${Dinheiro.formatar(resumo.pagoCentavos)}')
        ..writeln('A pagar: ${Dinheiro.formatar(resumo.aReceberCentavos)}');
    }
    if (entrega != null) b.writeln('Previsão de entrega: ${diaBr(entrega)}');
    b
      ..writeln()
      ..write('YGM Croches – Moda artesanal com alma ♡');
    return b.toString();
  }

  static String mensagemPronto({required String cliente, required String peca, required ResumoFinanceiro resumo}) {
    final b = StringBuffer()
      ..writeln('Olá, ${_primeiroNome(cliente)}! ♡')
      ..writeln('Sua peça *$peca* está pronta! 🧶');
    if (resumo.aReceberCentavos > 0) b.writeln('Valor restante: ${Dinheiro.formatar(resumo.aReceberCentavos)}');
    b.write('Vamos combinar a entrega?');
    return b.toString();
  }
}

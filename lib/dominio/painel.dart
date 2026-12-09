import 'dia.dart';
import 'resumo.dart';
import 'status.dart';

class PedidoPainel {
  const PedidoPainel({
    required this.id,
    required this.titulo,
    required this.cliente,
    required this.telefone,
    required this.status,
    required this.entrega,
    required this.entregueEm,
    required this.resumo,
  });

  final int id;
  final String titulo;
  final String cliente;
  final String telefone;
  final StatusPedido status;

  /// Dias (epochDay).
  final int? entrega;
  final int? entregueEm;
  final ResumoFinanceiro resumo;
}

class Painel {
  const Painel({
    required this.atrasados,
    required this.proximos,
    required this.aReceberCentavos,
    required this.ganhoMesCentavos,
    required this.orcamentosAbertos,
  });

  final List<PedidoPainel> atrasados;
  final List<PedidoPainel> proximos;
  final int aReceberCentavos;
  final int ganhoMesCentavos;
  final int orcamentosAbertos;
}

const diasProximasEntregas = 7;

List<PedidoPainel> _porEntrega(Iterable<PedidoPainel> l) => l.toList()..sort((a, b) => a.entrega!.compareTo(b.entrega!));

Painel montarPainel(List<PedidoPainel> pedidos, int hoje) {
  final ativos = pedidos.where((p) => p.status.ativo && p.entrega != null);
  final limite = hoje + diasProximasEntregas;
  return Painel(
    atrasados: _porEntrega(ativos.where((p) => p.entrega! < hoje)),
    proximos: _porEntrega(ativos.where((p) => p.entrega! >= hoje && p.entrega! <= limite)),
    aReceberCentavos: pedidos.where((p) => p.status.combinado).fold(0, (s, p) => s + p.resumo.aReceberCentavos),
    ganhoMesCentavos: pedidos
        .where((p) => p.status == StatusPedido.ENTREGUE && p.entregueEm != null && mesmoMes(p.entregueEm!, hoje))
        .fold(0, (s, p) => s + p.resumo.ganhoCentavos),
    orcamentosAbertos: pedidos.where((p) => p.status == StatusPedido.ORCAMENTO).length,
  );
}

/// Pedidos que merecem lembrete: ativos, com entrega atrasada ou em até [dias] dias.
List<PedidoPainel> selecionarLembretes(List<PedidoPainel> pedidos, int hoje, int dias) =>
    _porEntrega(pedidos.where((p) => p.status.ativo && p.entrega != null && p.entrega! <= hoje + dias));

String textoLembrete(PedidoPainel p, int hoje) {
  final entrega = p.entrega;
  if (entrega == null) return p.titulo;
  final dias = entrega - hoje;
  final quando = switch (dias) {
    < 0 => 'atrasado ${-dias} dia(s)',
    0 => 'entrega HOJE',
    1 => 'entrega amanhã',
    _ => 'entrega em $dias dias',
  };
  return '${p.titulo} (${p.cliente}): $quando';
}

import 'package:material_ui/material_ui.dart';

import '../dominio/dia.dart';
import '../dominio/dinheiro.dart';
import '../dominio/painel.dart';
import 'componentes.dart';
import 'loja.dart';
import 'tela_pedido.dart';
import 'tema.dart';

class Cabecalho extends StatelessWidget {
  const Cabecalho({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        children: [
          ClipOval(child: Image.asset('assets/logo.jpg', width: 110, height: 110, fit: BoxFit.cover, semanticLabel: 'Logo YGM Croches')),
          const SizedBox(height: 4),
          Text('YGM CROCHES', style: tema.textTheme.headlineSmall?.copyWith(color: tema.colorScheme.primary)),
          const Text('Moda Artesanal com Alma ♡', style: estiloAssinatura, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

void abrirPedido(BuildContext context, int id) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TelaPedido(pedidoId: id)));

class TelaPainel extends StatelessWidget {
  const TelaPainel({super.key, this.hoje});

  /// Para testes; padrão: hoje.
  final int? hoje;

  @override
  Widget build(BuildContext context) {
    final loja = LojaScope.of(context);
    final painel = montarPainel([for (final p in loja.pedidos) p.paraPainel()], hoje ?? diaDeHoje());
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        const Cabecalho(),
        Row(
          children: [
            Expanded(child: _Indicador('A receber', Dinheiro.formatar(painel.aReceberCentavos))),
            const SizedBox(width: 8),
            Expanded(child: _Indicador('Ganho no mês', Dinheiro.formatar(painel.ganhoMesCentavos))),
            const SizedBox(width: 8),
            Expanded(child: _Indicador('Orçamentos', '${painel.orcamentosAbertos}')),
          ],
        ),
        if (painel.atrasados.isNotEmpty) ...[
          const TituloSecao('Atrasados'),
          for (final p in painel.atrasados) _CartaoEntrega(p, atrasado: true),
        ],
        const TituloSecao('Entregas dos próximos 7 dias'),
        if (painel.proximos.isEmpty) const Vazio('Nenhuma entrega nos próximos 7 dias.'),
        for (final p in painel.proximos) _CartaoEntrega(p, atrasado: false),
        const TituloSecao('Lista de compras'),
        if (loja.compras.isEmpty) const Vazio('Nada para comprar. Materiais de pedidos aprovados aparecem aqui.'),
        for (final c in loja.compras)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Checkbox(value: false, onChanged: (_) => loja.alterar((r) => r.marcarComprado(c.id, true))),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${fmtQtd(c.quantidade)} ${c.unidade} · ${c.descricao}'),
                      Text('${c.titulo} – ${c.cliente}',
                          style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                Text(Dinheiro.formatar(Dinheiro.custoItem(c.quantidade, c.custoUnitarioCentavos))),
              ],
            ),
          ),
      ],
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador(this.rotulo, this.valor);
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return CartaoOuro(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: tema.textTheme.labelMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(valor, maxLines: 1, style: tema.textTheme.titleMedium?.copyWith(color: tema.colorScheme.primary)),
          ),
        ],
      ),
    );
  }
}

class _CartaoEntrega extends StatelessWidget {
  const _CartaoEntrega(this.p, {required this.atrasado});
  final PedidoPainel p;
  final bool atrasado;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return CartaoOuro(
      onTap: () => abrirPedido(context, p.id),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.titulo, style: tema.textTheme.titleMedium),
                Text(p.cliente, style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(p.entrega == null ? '' : diaBr(p.entrega!), style: TextStyle(color: atrasado ? Cores.alerta : tema.colorScheme.primary)),
              Text(p.status.rotulo, style: tema.textTheme.bodySmall?.copyWith(color: corStatus(p.status))),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../dominio/dia.dart';
import '../dominio/dinheiro.dart';
import '../dominio/status.dart';
import 'componentes.dart';
import 'loja.dart';
import 'tela_painel.dart';
import 'tema.dart';

enum FiltroPedidos {
  ativos('Em andamento'),
  orcamentos('Orçamentos'),
  entregues('Entregues'),
  todos('Todos');

  const FiltroPedidos(this.rotulo);
  final String rotulo;

  bool aceita(StatusPedido s) => switch (this) {
        FiltroPedidos.ativos => s.ativo,
        FiltroPedidos.orcamentos => s == StatusPedido.ORCAMENTO,
        FiltroPedidos.entregues => s == StatusPedido.ENTREGUE,
        FiltroPedidos.todos => true,
      };
}

class TelaPedidos extends StatefulWidget {
  const TelaPedidos({super.key});

  @override
  State<TelaPedidos> createState() => _TelaPedidosState();
}

class _TelaPedidosState extends State<TelaPedidos> {
  var _filtro = FiltroPedidos.ativos;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final lista = [for (final p in LojaScope.of(context).pedidos) p.paraPainel()].where((p) => _filtro.aceita(p.status)).toList();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              for (final f in FiltroPedidos.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(selected: _filtro == f, label: Text(f.rotulo), onSelected: (_) => setState(() => _filtro = f)),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              if (lista.isEmpty) const Vazio('Nenhum pedido aqui. Toque em + para criar um orçamento.'),
              for (final p in lista)
                CartaoOuro(
                  onTap: () => abrirPedido(context, p.id),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.titulo, style: tema.textTheme.titleMedium),
                            Text(p.cliente, style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
                            Text(p.entrega == null ? 'Sem data de entrega' : 'Entrega: ${diaBr(p.entrega!)}', style: tema.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(Dinheiro.formatar(p.resumo.totalCentavos),
                              style: tema.textTheme.titleMedium?.copyWith(color: tema.colorScheme.primary)),
                          Text(p.status.rotulo, style: tema.textTheme.bodySmall?.copyWith(color: corStatus(p.status))),
                          if (p.status.combinado && p.resumo.aReceberCentavos > 0)
                            Text('Falta ${Dinheiro.formatar(p.resumo.aReceberCentavos)}',
                                style: tema.textTheme.bodySmall?.copyWith(color: Cores.alerta)),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

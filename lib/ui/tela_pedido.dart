import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../dados/entidades.dart';
import '../dominio/dia.dart';
import '../dominio/dinheiro.dart';
import '../dominio/status.dart';
import '../dominio/whatsapp.dart';
import 'componentes.dart';
import 'loja.dart';
import 'tela_cadastros.dart';
import 'tema.dart';

Future<void> abrirWhatsApp(BuildContext context, String telefone, String texto, {String semTelefone = 'Cadastre o WhatsApp da cliente (com DDD)'}) async {
  final link = WhatsApp.link(telefone, texto);
  if (link == null) {
    avisar(context, semTelefone);
    return;
  }
  final abriu = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  if (!abriu && context.mounted) avisar(context, 'Não foi possível abrir o WhatsApp');
}

class TelaPedido extends StatefulWidget {
  const TelaPedido({super.key, required this.pedidoId});

  /// 0 = novo orçamento.
  final int pedidoId;

  @override
  State<TelaPedido> createState() => _TelaPedidoState();
}

class _TelaPedidoState extends State<TelaPedido> {
  final _titulo = TextEditingController();
  final _descricao = TextEditingController();
  final _maoDeObra = TextEditingController();
  final _obs = TextEditingController();
  var _clienteId = 0;
  int? _entrega;
  var _status = StatusPedido.ORCAMENTO;
  var _versaoSeletor = 0;
  var _iniciado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) return;
    _iniciado = true;
    final p = LojaScope.ler(context).pedido(widget.pedidoId)?.pedido;
    if (p != null) {
      _clienteId = p.clienteId;
      _titulo.text = p.titulo;
      _descricao.text = p.descricao;
      _entrega = p.dataEntrega;
      _maoDeObra.text = Dinheiro.semSimbolo(p.maoDeObraCentavos);
      _status = p.status;
      _obs.text = p.observacoes;
    }
  }

  @override
  void dispose() {
    for (final c in [_titulo, _descricao, _maoDeObra, _obs]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _maoDeObraCentavos => Dinheiro.parse(_maoDeObra.text);
  bool get _maoDeObraInvalida => _maoDeObra.text.trim().isNotEmpty && _maoDeObraCentavos == null;
  bool get _podeSalvar => _clienteId != 0 && _titulo.text.trim().isNotEmpty && !_maoDeObraInvalida;

  Future<void> _salvar(PedidoCompleto? completo, [StatusPedido? novoStatus]) async {
    final status = novoStatus ?? _status;
    setState(() => _status = status);
    final loja = LojaScope.ler(context);
    final base = completo?.pedido ?? Pedido(clienteId: _clienteId, titulo: _titulo.text, dataPedido: diaDeHoje());
    final p = base.copiar(
      clienteId: _clienteId,
      titulo: _titulo.text.trim(),
      descricao: _descricao.text.trim(),
      dataEntrega: () => _entrega,
      maoDeObraCentavos: _maoDeObraCentavos ?? 0,
      status: status,
      observacoes: _obs.text.trim(),
    );
    final id = await loja.alterar((r) => r.salvarPedido(p));
    if (!mounted) return;
    if (completo == null) {
      Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => TelaPedido(pedidoId: id)));
    } else {
      avisar(context, 'Pedido salvo');
    }
  }

  Future<void> _escolherCliente(int? id) async {
    if (id == -1) {
      final novo = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => const TelaCliente(clienteId: 0)));
      if (!mounted) return;
      setState(() {
        if (novo != null) _clienteId = novo;
        _versaoSeletor++;
      });
    } else if (id != null) {
      setState(() => _clienteId = id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loja = LojaScope.of(context);
    final completo = widget.pedidoId == 0 ? null : loja.pedido(widget.pedidoId);
    if (widget.pedidoId != 0 && completo == null) return Scaffold(appBar: AppBar(title: const Text('Pedido')));
    final tema = Theme.of(context);
    void atualizar(String _) => setState(() {});

    return Scaffold(
      appBar: AppBar(title: const Text('Pedido')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
        children: [
          const TituloSecao('Peça'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: DropdownButtonFormField<int>(
              key: ValueKey('cliente-$_clienteId-$_versaoSeletor-${loja.clientes.length}'),
              initialValue: loja.cliente(_clienteId) == null ? null : _clienteId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Cliente'),
              items: [
                for (final c in loja.clientes) DropdownMenuItem(value: c.id, child: Text(c.nome, overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: -1, child: Text('+ Nova cliente', style: TextStyle(color: tema.colorScheme.primary))),
              ],
              onChanged: _escolherCliente,
            ),
          ),
          CampoTexto('Peça (ex.: Vestido longo marrom)', _titulo, aoMudar: atualizar),
          CampoTexto('Descrição / detalhes', _descricao, linhas: 2),
          CampoData('Data de entrega', _entrega, (d) => setState(() => _entrega = d)),
          CampoTexto('Mão de obra (R\$)', _maoDeObra, teclado: Teclado.decimal, erro: _maoDeObraInvalida, aoMudar: atualizar),
          CampoTexto('Observações', _obs, linhas: 2),
          if (completo != null) ...[
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('Situação', style: tema.textTheme.labelLarge)),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in StatusPedido.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        selected: _status == s,
                        label: Text(s.rotulo),
                        onSelected: (_) => _podeSalvar ? _salvar(completo, s) : setState(() => _status = s),
                      ),
                    ),
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FilledButton(
              onPressed: _podeSalvar ? () => _salvar(completo) : null,
              child: Text(completo == null ? 'Criar orçamento' : 'Salvar alterações'),
            ),
          ),
          if (completo != null) ..._detalhes(context, completo),
        ],
      ),
    );
  }

  List<Widget> _detalhes(BuildContext context, PedidoCompleto completo) {
    final loja = LojaScope.ler(context);
    final tema = Theme.of(context);
    final resumo = completo.resumo;
    final pagamentos = [...completo.pagamentos]..sort((a, b) => a.data.compareTo(b.data));
    return [
      const TituloSecao('Materiais (pagos pela cliente)'),
      if (completo.materiais.isEmpty) const Vazio('Nenhum material lançado.'),
      for (final m in completo.materiais)
        Row(
          children: [
            Checkbox(value: m.comprado, onChanged: (c) => loja.alterar((r) => r.marcarComprado(m.id, c ?? false))),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.descricao),
                  Text(
                    '${fmtQtd(m.quantidade)} ${m.unidade} × ${Dinheiro.formatar(m.custoUnitarioCentavos)}${m.comprado ? ' · comprado' : ''}',
                    style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Text(Dinheiro.formatar(Dinheiro.custoItem(m.quantidade, m.custoUnitarioCentavos))),
            IconButton(
              tooltip: 'Remover material',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => loja.alterar((r) => r.excluirPedidoMaterial(m.id)),
            ),
          ],
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Adicionar material'),
          onPressed: () async {
            final pm = await showDialog<PedidoMaterial>(context: context, builder: (_) => _DialogoMaterial(loja.materiais));
            if (pm != null) {
              await loja.alterar((r) => r.salvarPedidoMaterial(PedidoMaterial(
                    pedidoId: completo.pedido.id,
                    materialId: pm.materialId,
                    descricao: pm.descricao,
                    quantidade: pm.quantidade,
                    unidade: pm.unidade,
                    custoUnitarioCentavos: pm.custoUnitarioCentavos,
                  )));
            }
          },
        ),
      ),
      const TituloSecao('Pagamentos'),
      if (pagamentos.isEmpty) const Vazio('Nenhum pagamento registrado.'),
      for (final pg in pagamentos)
        Row(
          children: [
            Expanded(child: Text('${diaBr(pg.data)} · ${pg.forma}')),
            Text(Dinheiro.formatar(pg.valorCentavos), style: const TextStyle(color: Cores.ok)),
            IconButton(
              tooltip: 'Remover pagamento',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => loja.alterar((r) => r.excluirPagamento(pg.id)),
            ),
          ],
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Registrar pagamento'),
          onPressed: () async {
            final r = await showDialog<(int, String)>(context: context, builder: (_) => _DialogoPagamento(resumo.aReceberCentavos));
            if (r != null) {
              await loja.alterar((repo) => repo.salvarPagamento(
                    Pagamento(pedidoId: completo.pedido.id, valorCentavos: r.$1, data: diaDeHoje(), forma: r.$2),
                  ));
            }
          },
        ),
      ),
      const TituloSecao('Resumo'),
      CartaoOuro(
        child: Column(
          children: [
            LinhaValor('Materiais', Dinheiro.formatar(resumo.materialCentavos)),
            LinhaValor('Mão de obra', Dinheiro.formatar(resumo.maoDeObraCentavos)),
            LinhaValor('Preço final', Dinheiro.formatar(resumo.totalCentavos), destaque: true),
            LinhaValor('Pago', Dinheiro.formatar(resumo.pagoCentavos), cor: Cores.ok),
            LinhaValor('A receber', Dinheiro.formatar(resumo.aReceberCentavos), cor: resumo.aReceberCentavos > 0 ? Cores.alerta : Cores.ok),
            LinhaValor('Seu ganho', Dinheiro.formatar(resumo.ganhoCentavos), destaque: true),
          ],
        ),
      ),
      const TituloSecao('WhatsApp'),
      Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: () => abrirWhatsApp(
                context,
                completo.cliente.telefone,
                WhatsApp.mensagemOrcamento(
                  cliente: completo.cliente.nome,
                  peca: completo.pedido.titulo,
                  itens: [
                    for (final m in completo.materiais) ItemMensagem(m.descricao, Dinheiro.custoItem(m.quantidade, m.custoUnitarioCentavos)),
                  ],
                  resumo: resumo,
                  entrega: completo.pedido.dataEntrega,
                ),
              ),
              child: const Text('Enviar orçamento'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: () => abrirWhatsApp(
                context,
                completo.cliente.telefone,
                WhatsApp.mensagemPronto(cliente: completo.cliente.nome, peca: completo.pedido.titulo, resumo: resumo),
              ),
              child: const Text('Avisar: pronto'),
            ),
          ),
        ],
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: TextButton(
            onPressed: () async {
              final ok = await confirmar(
                context,
                titulo: 'Excluir pedido?',
                texto: '"${completo.pedido.titulo}" e seus materiais e pagamentos serão apagados. Isso não pode ser desfeito.',
                acao: 'Excluir',
              );
              if (!ok || !context.mounted) return;
              Navigator.pop(context);
              await loja.alterar((r) => r.excluirPedido(completo.pedido.id));
            },
            child: const Text('Excluir pedido', style: TextStyle(color: Cores.alerta)),
          ),
        ),
      ),
    ];
  }
}

class _DialogoMaterial extends StatefulWidget {
  const _DialogoMaterial(this.catalogo);
  final List<MaterialCatalogo> catalogo;

  @override
  State<_DialogoMaterial> createState() => _DialogoMaterialState();
}

class _DialogoMaterialState extends State<_DialogoMaterial> {
  int? _materialId;
  final _descricao = TextEditingController();
  final _quantidade = TextEditingController(text: '1');
  final _unidade = TextEditingController(text: 'novelo');
  final _custo = TextEditingController();

  @override
  void dispose() {
    for (final c in [_descricao, _quantidade, _unidade, _custo]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qtd = lerQtd(_quantidade.text);
    final custo = Dinheiro.parse(_custo.text);
    void atualizar(String _) => setState(() {});
    final ok = _descricao.text.trim().isNotEmpty && qtd != null && qtd > 0 && custo != null;
    return AlertDialog(
      title: const Text('Material do pedido'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.catalogo.isNotEmpty)
              DropdownButtonFormField<int>(
                initialValue: _materialId,
                isExpanded: true,
                hint: const Text('Escolher do catálogo (opcional)'),
                items: [
                  for (final m in widget.catalogo)
                    DropdownMenuItem(value: m.id, child: Text('${m.nome} ${m.cor}'.trim(), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (id) {
                  final m = widget.catalogo.firstWhere((m) => m.id == id);
                  setState(() {
                    _materialId = m.id;
                    _descricao.text = m.descricaoCompleta;
                    _unidade.text = m.unidade;
                    _custo.text = Dinheiro.semSimbolo(m.custoUnitarioCentavos);
                  });
                },
              ),
            CampoTexto('Descrição (ex.: Linha Anne marrom)', _descricao, aoMudar: atualizar),
            Row(
              children: [
                Expanded(child: CampoTexto('Qtd.', _quantidade, teclado: Teclado.decimal, erro: qtd == null, aoMudar: atualizar)),
                const SizedBox(width: 8),
                Expanded(child: CampoTexto('Unidade', _unidade)),
              ],
            ),
            CampoTexto('Custo por unidade (R\$)', _custo,
                teclado: Teclado.decimal, erro: _custo.text.trim().isNotEmpty && custo == null, aoMudar: atualizar),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: ok
              ? () => Navigator.pop(
                    context,
                    PedidoMaterial(
                      pedidoId: 0,
                      materialId: _materialId,
                      descricao: _descricao.text.trim(),
                      quantidade: qtd,
                      unidade: _unidade.text.trim(),
                      custoUnitarioCentavos: custo,
                    ),
                  )
              : null,
          child: const Text('Adicionar'),
        ),
      ],
    );
  }
}

class _DialogoPagamento extends StatefulWidget {
  const _DialogoPagamento(this.sugestao);
  final int sugestao;

  @override
  State<_DialogoPagamento> createState() => _DialogoPagamentoState();
}

class _DialogoPagamentoState extends State<_DialogoPagamento> {
  late final _valor = TextEditingController(text: widget.sugestao > 0 ? Dinheiro.semSimbolo(widget.sugestao) : '');
  var _forma = 'Pix';

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cent = Dinheiro.parse(_valor.text);
    return AlertDialog(
      title: const Text('Registrar pagamento'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CampoTexto('Valor (R\$)', _valor,
              teclado: Teclado.decimal, erro: _valor.text.trim().isNotEmpty && cent == null, aoMudar: (_) => setState(() {})),
          Wrap(
            spacing: 6,
            children: [
              for (final f in const ['Pix', 'Dinheiro', 'Cartão'])
                FilterChip(selected: _forma == f, label: Text(f), onSelected: (_) => setState(() => _forma = f)),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: cent != null && cent > 0 ? () => Navigator.pop(context, (cent, _forma)) : null,
          child: const Text('Registrar'),
        ),
      ],
    );
  }
}

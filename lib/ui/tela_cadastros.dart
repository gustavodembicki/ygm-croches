import 'package:material_ui/material_ui.dart';

import '../dados/entidades.dart';
import '../dominio/dinheiro.dart';
import '../dominio/whatsapp.dart';
import 'componentes.dart';
import 'loja.dart';
import 'tela_pedido.dart';
import 'tema.dart';

class TelaClientes extends StatelessWidget {
  const TelaClientes({super.key});

  @override
  Widget build(BuildContext context) {
    final clientes = LojaScope.of(context).clientes;
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (clientes.isEmpty) const Vazio('Nenhuma cliente cadastrada. Toque em + para adicionar.'),
        for (final c in clientes)
          CartaoOuro(
            onTap: () => Navigator.push(context, MaterialPageRoute<int>(builder: (_) => TelaCliente(clienteId: c.id))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(c.nome, style: tema.textTheme.titleMedium),
                if (c.telefone.trim().isNotEmpty) Text(c.telefone, style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Cadastro de cliente. Ao salvar, volta com o id da cliente (usado no "+ Nova cliente" do pedido).
class TelaCliente extends StatefulWidget {
  const TelaCliente({super.key, required this.clienteId});

  /// 0 = nova cliente.
  final int clienteId;

  @override
  State<TelaCliente> createState() => _TelaClienteState();
}

class _TelaClienteState extends State<TelaCliente> {
  final _nome = TextEditingController();
  final _telefone = TextEditingController();
  final _medidas = TextEditingController();
  final _obs = TextEditingController();
  var _iniciado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) return;
    _iniciado = true;
    final c = LojaScope.ler(context).cliente(widget.clienteId);
    if (c != null) {
      _nome.text = c.nome;
      _telefone.text = c.telefone;
      _medidas.text = c.medidas;
      _obs.text = c.observacoes;
    }
  }

  @override
  void dispose() {
    for (final c in [_nome, _telefone, _medidas, _obs]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loja = LojaScope.of(context);
    final cliente = loja.cliente(widget.clienteId);
    final telefoneOk = _telefone.text.trim().isEmpty || WhatsApp.normalizarTelefone(_telefone.text) != null;
    void atualizar(String _) => setState(() {});

    return Scaffold(
      appBar: AppBar(title: const Text('Cliente')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
        children: [
          const TituloSecao('Cliente'),
          CampoTexto('Nome', _nome, aoMudar: atualizar),
          CampoTexto('WhatsApp com DDD (ex.: 41 99999-9999)', _telefone, teclado: Teclado.telefone, erro: !telefoneOk, aoMudar: atualizar),
          CampoTexto('Medidas (busto, cintura, quadril, comprimento…)', _medidas, linhas: 3),
          CampoTexto('Observações', _obs, linhas: 2),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FilledButton(
              onPressed: _nome.text.trim().isNotEmpty && telefoneOk
                  ? () async {
                      final c = (cliente ?? const Cliente(nome: '')).copiar(
                        nome: _nome.text.trim(),
                        telefone: _telefone.text.trim(),
                        medidas: _medidas.text.trim(),
                        observacoes: _obs.text.trim(),
                      );
                      final id = await loja.alterar((r) => r.salvarCliente(c));
                      if (context.mounted) Navigator.pop(context, id);
                    }
                  : null,
              child: const Text('Salvar'),
            ),
          ),
          if (cliente != null) ...[
            OutlinedButton(
              onPressed: () => abrirWhatsApp(context, cliente.telefone, 'Olá, ${cliente.nome.trim().split(' ').first}! ♡',
                  semTelefone: 'Telefone inválido'),
              child: const Text('Conversar no WhatsApp'),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: TextButton(
                  onPressed: () async {
                    final excluiu = await loja.alterar((r) => r.excluirCliente(cliente));
                    if (!context.mounted) return;
                    if (excluiu) {
                      Navigator.pop(context);
                    } else {
                      avisar(context, 'Esta cliente tem pedidos; exclua os pedidos antes.');
                    }
                  },
                  child: const Text('Excluir cliente', style: TextStyle(color: Cores.alerta)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class TelaMateriais extends StatelessWidget {
  const TelaMateriais({super.key});

  @override
  Widget build(BuildContext context) {
    final materiais = LojaScope.of(context).materiais;
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Catálogo de linhas e fios com o preço de referência. Ao lançar um material num pedido, o preço é copiado — mudar aqui não altera pedidos antigos.',
            style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant),
          ),
        ),
        if (materiais.isEmpty) const Vazio('Nenhum material cadastrado.'),
        for (final m in materiais)
          CartaoOuro(
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TelaMaterial(materialId: m.id))),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.nome, style: tema.textTheme.titleMedium),
                      Text([m.marca, m.cor].where((s) => s.trim().isNotEmpty).join(' · '),
                          style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
                      if (m.quantidadeSobra > 0) Text('Sobra: ${fmtQtd(m.quantidadeSobra)} ${m.unidade}', style: tema.textTheme.bodySmall),
                    ],
                  ),
                ),
                Text('${Dinheiro.formatar(m.custoUnitarioCentavos)}/${m.unidade}', style: TextStyle(color: tema.colorScheme.primary)),
              ],
            ),
          ),
      ],
    );
  }
}

class TelaMaterial extends StatefulWidget {
  const TelaMaterial({super.key, required this.materialId});

  /// 0 = novo material.
  final int materialId;

  @override
  State<TelaMaterial> createState() => _TelaMaterialState();
}

class _TelaMaterialState extends State<TelaMaterial> {
  final _nome = TextEditingController();
  final _marca = TextEditingController();
  final _cor = TextEditingController();
  final _unidade = TextEditingController(text: 'novelo');
  final _custo = TextEditingController();
  final _sobra = TextEditingController(text: '0');
  var _iniciado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) return;
    _iniciado = true;
    final m = LojaScope.ler(context).material(widget.materialId);
    if (m != null) {
      _nome.text = m.nome;
      _marca.text = m.marca;
      _cor.text = m.cor;
      _unidade.text = m.unidade;
      _custo.text = Dinheiro.semSimbolo(m.custoUnitarioCentavos);
      _sobra.text = fmtQtd(m.quantidadeSobra);
    }
  }

  @override
  void dispose() {
    for (final c in [_nome, _marca, _cor, _unidade, _custo, _sobra]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loja = LojaScope.of(context);
    final material = loja.material(widget.materialId);
    final custo = Dinheiro.parse(_custo.text);
    final sobra = lerQtd(_sobra.text);
    void atualizar(String _) => setState(() {});

    return Scaffold(
      appBar: AppBar(title: const Text('Material')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
        children: [
          const TituloSecao('Material'),
          CampoTexto('Nome (ex.: Linha Anne 500)', _nome, aoMudar: atualizar),
          CampoTexto('Marca', _marca),
          CampoTexto('Cor', _cor),
          CampoTexto('Unidade (novelo, cone, grama, metro)', _unidade),
          CampoTexto('Preço por unidade (R\$)', _custo,
              teclado: Teclado.decimal, erro: _custo.text.trim().isNotEmpty && custo == null, aoMudar: atualizar),
          CampoTexto('Sobra guardada (quantidade)', _sobra, teclado: Teclado.decimal, erro: sobra == null, aoMudar: atualizar),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FilledButton(
              onPressed: _nome.text.trim().isNotEmpty && custo != null && sobra != null
                  ? () async {
                      final m = MaterialCatalogo(
                        id: material?.id ?? 0,
                        nome: _nome.text.trim(),
                        marca: _marca.text.trim(),
                        cor: _cor.text.trim(),
                        unidade: _unidade.text.trim(),
                        custoUnitarioCentavos: custo,
                        quantidadeSobra: sobra,
                        observacoes: material?.observacoes ?? '',
                      );
                      await loja.alterar((r) => r.salvarMaterial(m));
                      if (context.mounted) Navigator.pop(context);
                    }
                  : null,
              child: const Text('Salvar'),
            ),
          ),
          if (material != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: TextButton(
                  onPressed: () async {
                    await loja.alterar((r) => r.excluirMaterial(material));
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Excluir material', style: TextStyle(color: Cores.alerta)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

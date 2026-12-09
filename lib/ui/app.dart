import 'package:material_ui/material_ui.dart';

import 'atualizacao_ui.dart';
import 'loja.dart';
import 'tela_cadastros.dart';
import 'tela_config.dart';
import 'tela_painel.dart';
import 'tela_pedido.dart';
import 'tela_pedidos.dart';
import 'tema.dart';

class AppYgm extends StatelessWidget {
  const AppYgm({super.key, required this.loja, this.atualizacao, this.hoje});

  final Loja loja;
  final ControleAtualizacao? atualizacao;

  /// Para testes; padrão: hoje.
  final int? hoje;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'YGM Croches',
        debugShowCheckedModeBanner: false,
        theme: temaYgm(),
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => LojaScope(
          loja: loja,
          child: AtualizacaoScope(controle: atualizacao, child: CamadaAtualizacao(controle: atualizacao, child: child!)),
        ),
        home: TelaInicial(hoje: hoje),
      );
}

class _Aba {
  const _Aba(this.rotulo, this.icone, this.iconeSelecionado);
  final String rotulo;
  final IconData icone;
  final IconData iconeSelecionado;
}

const _abas = [
  _Aba('Início', Icons.home_outlined, Icons.home),
  _Aba('Pedidos', Icons.receipt_outlined, Icons.receipt),
  _Aba('Clientes', Icons.people_outline, Icons.people),
  _Aba('Materiais', Icons.inventory_2_outlined, Icons.inventory_2),
];

class TelaInicial extends StatefulWidget {
  const TelaInicial({super.key, this.hoje});
  final int? hoje;

  @override
  State<TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<TelaInicial> {
  var _aba = 0;

  void _novo() {
    final Widget tela = switch (_aba) {
      2 => const TelaCliente(clienteId: 0),
      3 => const TelaMaterial(materialId: 0),
      _ => const TelaPedido(pedidoId: 0),
    };
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => tela));
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // Voltar numa aba que não é o Início leva ao Início.
        canPop: _aba == 0,
        onPopInvokedWithResult: (saiu, _) {
          if (!saiu) setState(() => _aba = 0);
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(_aba == 0 ? '' : _abas[_aba].rotulo),
            actions: [
              if (_aba == 0)
                IconButton(
                  tooltip: 'Configurações',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const TelaConfig())),
                ),
            ],
          ),
          body: IndexedStack(
            index: _aba,
            children: [TelaPainel(hoje: widget.hoje), const TelaPedidos(), const TelaClientes(), const TelaMateriais()],
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: _aba <= 1 ? 'Novo pedido' : 'Adicionar',
            onPressed: _novo,
            child: const Icon(Icons.add),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _aba,
            onDestinationSelected: (i) => setState(() => _aba = i),
            destinations: [
              for (final a in _abas) NavigationDestination(icon: Icon(a.icone), selectedIcon: Icon(a.iconeSelecionado), label: a.rotulo),
            ],
          ),
        ),
      );
}

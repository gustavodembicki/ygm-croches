import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ygm_croches/dados/entidades.dart';
import 'package:ygm_croches/dados/repositorio.dart';
import 'package:ygm_croches/dominio/dia.dart';
import 'package:ygm_croches/dominio/status.dart';
import 'package:ygm_croches/servicos/atualizador.dart';
import 'package:ygm_croches/servicos/plataforma.dart';
import 'package:ygm_croches/ui/app.dart';
import 'package:ygm_croches/ui/atualizacao_ui.dart';
import 'package:ygm_croches/ui/loja.dart';

import 'apoio.dart';

/// Gera as capturas de tela em build/capturas/ (o CI publica como artefato e o README mostra em docs/capturas/).
/// Usa as fontes Roboto e Material Icons do Flutter SDK; no celular, títulos e assinatura usam as fontes
/// serifada e cursiva do Android.
const _pasta = 'build/capturas';

class _PlataformaFalsa extends Plataforma {
  const _PlataformaFalsa();
  @override
  Future<VersaoInstalada> versao() async => const VersaoInstalada(104, '0.3.4');
}

Future<void> _carregarFontes() async {
  final raiz = Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final fontes = '$raiz/bin/cache/artifacts/material_fonts';
  Future<void> carregar(String familia, List<String> arquivos) async {
    final loader = FontLoader(familia);
    for (final a in arquivos) {
      final f = File('$fontes/$a');
      if (f.existsSync()) loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }

  const roboto = ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'];
  for (final familia in ['Roboto', 'serif', 'cursive']) {
    await carregar(familia, roboto);
  }
  await carregar('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

void main() {
  final hoje = diaDe(DateTime(2026, 12, 7));
  final chave = GlobalKey();

  Future<void> capturar(WidgetTester tester, String nome) async {
    await tester.pumpAndSettle();
    final limite = chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final png = await tester.runAsync(() async {
      final imagem = await limite.toImage(pixelRatio: 2);
      return (await imagem.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    Directory(_pasta).createSync(recursive: true);
    File('$_pasta/$nome.png').writeAsBytesSync(png!);
  }

  testWidgets('capturas das telas', (tester) async {
    SharedPreferences.setMockInitialValues({});
    debugDisableShadows = false; // o flutter_test desenha sombras como borda preta por padrão
    await tester.runAsync(_carregarFontes);
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final (loja, controle) = (await tester.runAsync(() async {
      final (db, _) = await bancoDeTeste();
      final repo = Repositorio(db, hoje: () => hoje);
      final ana = await repo.salvarCliente(const Cliente(nome: 'Ana Souza', telefone: '(41) 99999-8888', medidas: 'Busto 92, cintura 74'));
      final bia = await repo.salvarCliente(const Cliente(nome: 'Beatriz Lima', telefone: '41 98888-7777'));
      final vestido = await repo.salvarPedido(Pedido(
          clienteId: ana, titulo: 'Vestido longo marrom', descricao: 'Ponto pipoca, alças finas', status: StatusPedido.EM_PRODUCAO,
          dataPedido: hoje - 10, dataEntrega: hoje + 3, maoDeObraCentavos: 18000));
      await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: vestido, descricao: 'Linha Anne · Marrom', quantidade: 2, custoUnitarioCentavos: 1500));
      await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: vestido, descricao: 'Botões de madeira', custoUnitarioCentavos: 1250, comprado: true));
      await repo.salvarPagamento(Pagamento(pedidoId: vestido, valorCentavos: 10000, data: hoje - 10));
      final bolsa = await repo.salvarPedido(Pedido(
          clienteId: bia, titulo: 'Bolsa de praia', status: StatusPedido.APROVADO, dataPedido: hoje - 5, dataEntrega: hoje - 1, maoDeObraCentavos: 9000));
      await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: bolsa, descricao: 'Fio de malha · Areia', quantidade: 1.5, unidade: 'cone', custoUnitarioCentavos: 3200));
      await repo.salvarPedido(Pedido(clienteId: bia, titulo: 'Top cropped', dataPedido: hoje, maoDeObraCentavos: 6000));
      await repo.salvarPedido(Pedido(
          clienteId: ana, titulo: 'Saia midi', status: StatusPedido.ENTREGUE, dataPedido: hoje - 20, dataEntrega: hoje - 6, maoDeObraCentavos: 12000));
      await repo.salvarMaterial(const MaterialCatalogo(nome: 'Linha Anne', marca: 'Círculo', cor: 'Marrom', custoUnitarioCentavos: 1500, quantidadeSobra: 2));
      await repo.salvarMaterial(const MaterialCatalogo(nome: 'Fio de malha', cor: 'Areia', unidade: 'cone', custoUnitarioCentavos: 3200));
      final loja = Loja(repo);
      await loja.recarregar();
      const apk = 'https://github.com/ygm/versoes/releases/download/v0.3.5/ygm-croches-0.3.5.apk';
      final atualizador = Atualizador(
        pastaCache: () async => Directory.systemTemp,
        repo: 'ygm/versoes',
        plataforma: const _PlataformaFalsa(),
        abrir: (url) async => Download(
            Stream.value(utf8.encode('{"versionCode":105,"versionName":"0.3.5","url":"$apk","sha256":"${'a' * 64}","notas":"App em Flutter: mais rápido e com a mesma cara ♡"}')
                ),
            -1),
      );
      return (loja, ControleAtualizacao(atualizador));
    }))!;

    await tester.pumpWidget(RepaintBoundary(key: chave, child: AppYgm(loja: loja, atualizacao: controle, hoje: hoje)));
    // O logo é decodificado fora do relógio falso dos testes: carrega antes de capturar.
    await tester.runAsync(() => precacheImage(const AssetImage('assets/logo.jpg'), tester.element(find.byType(TelaInicial))));
    await capturar(tester, '1-painel');

    await tester.tap(find.text('Pedidos'));
    await capturar(tester, '2-pedidos');

    await tester.tap(find.text('Vestido longo marrom'));
    await capturar(tester, '3-pedido');
    await tester.scrollUntilVisible(find.text('Avisar: pronto'), 400, scrollable: find.byType(Scrollable).first);
    await capturar(tester, '4-pedido-resumo');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clientes'));
    await capturar(tester, '5-clientes');
    await tester.tap(find.text('Materiais'));
    await capturar(tester, '6-materiais');

    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurações'));
    await capturar(tester, '7-configuracoes');

    await tester.runAsync(() => controle.verificar());
    await capturar(tester, '8-atualizacao');
    expect(find.text('Nova versão 0.3.5'), findsOneWidget);

    debugDisableShadows = true;
    await tester.runAsync(() => loja.repo.db.close());
  });
}

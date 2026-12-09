import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ygm_croches/dados/entidades.dart';
import 'package:ygm_croches/dados/repositorio.dart';
import 'package:ygm_croches/dominio/dia.dart';
import 'package:ygm_croches/dominio/status.dart';
import 'package:ygm_croches/ui/app.dart';
import 'package:ygm_croches/ui/loja.dart';

import 'apoio.dart';

/// As telas abrem com dados reais do banco e mostram os valores certos.
void main() {
  final hoje = diaDe(DateTime(2026, 12, 7));

  Future<Loja> lojaComDados(WidgetTester tester) async => (await tester.runAsync(() async {
        final (db, _) = await bancoDeTeste();
        final repo = Repositorio(db, hoje: () => hoje);
        final ana = await repo.salvarCliente(const Cliente(nome: 'Ana Souza', telefone: '41 99999-8888'));
        final vestido = await repo.salvarPedido(Pedido(
            clienteId: ana, titulo: 'Vestido longo', status: StatusPedido.EM_PRODUCAO, dataPedido: hoje, dataEntrega: hoje + 3, maoDeObraCentavos: 18000));
        await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: vestido, descricao: 'Linha Anne marrom', quantidade: 2, custoUnitarioCentavos: 1500));
        await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: vestido, descricao: 'Botões', custoUnitarioCentavos: 1250, comprado: true));
        await repo.salvarPagamento(Pagamento(pedidoId: vestido, valorCentavos: 10000, data: hoje));
        await repo.salvarPedido(Pedido(clienteId: ana, titulo: 'Bolsa', status: StatusPedido.APROVADO, dataPedido: hoje, dataEntrega: hoje - 1));
        await repo.salvarPedido(Pedido(clienteId: ana, titulo: 'Top', dataPedido: hoje));
        await repo.salvarMaterial(const MaterialCatalogo(nome: 'Linha Anne', cor: 'Marrom', custoUnitarioCentavos: 1500, quantidadeSobra: 2));
        final loja = Loja(repo);
        await loja.recarregar();
        return loja;
      }))!;

  testWidgets('Início, Pedidos, Pedido, Clientes e Materiais', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    final loja = await lojaComDados(tester);
    await tester.pumpWidget(AppYgm(loja: loja, hoje: hoje));
    await tester.pumpAndSettle();

    // Início
    expect(find.text('YGM CROCHES'), findsOneWidget);
    expect(find.text('R\$ 122,50'), findsOneWidget); // a receber: 30 + 12,50 + 180 - 100 (Bolsa = 0)
    expect(find.text('Atrasados'.toUpperCase()), findsOneWidget);
    expect(find.text('Bolsa'), findsOneWidget);
    expect(find.text('Vestido longo'), findsOneWidget);
    expect(find.text('2 novelo · Linha Anne marrom'), findsOneWidget); // lista de compras (botões já comprados)

    // Pedidos
    await tester.tap(find.text('Pedidos'));
    await tester.pumpAndSettle();
    expect(find.text('Falta R\$ 122,50'), findsOneWidget);
    expect(find.text('Top'), findsNothing); // orçamento fica no filtro "Orçamentos"
    await tester.tap(find.text('Orçamentos'));
    await tester.pumpAndSettle();
    expect(find.text('Top'), findsOneWidget);
    await tester.tap(find.text('Em andamento'));
    await tester.pumpAndSettle();

    // Pedido
    await tester.tap(find.text('Vestido longo').last);
    await tester.pumpAndSettle();
    expect(find.text('Salvar alterações'), findsOneWidget);
    expect(find.text('Ana Souza'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Seu ganho'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('R\$ 222,50'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Clientes e Materiais
    await tester.tap(find.text('Clientes'));
    await tester.pumpAndSettle();
    expect(find.text('41 99999-8888'), findsOneWidget);
    await tester.tap(find.text('Materiais'));
    await tester.pumpAndSettle();
    expect(find.text('R\$ 15,00/novelo'), findsOneWidget);
    expect(find.text('Sobra: 2 novelo'), findsOneWidget);

    await tester.runAsync(() => loja.repo.db.close());
  });
}

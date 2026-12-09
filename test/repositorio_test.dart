import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ygm_croches/dados/entidades.dart';
import 'package:ygm_croches/dados/repositorio.dart';
import 'package:ygm_croches/dominio/dia.dart';
import 'package:ygm_croches/dominio/status.dart';

import 'apoio.dart';

void main() {
  late Database db;
  late Repositorio repo;
  final hoje = diaDe(DateTime(2026, 12, 7));

  setUp(() async {
    (db, _) = await bancoDeTeste();
    repo = Repositorio(db, hoje: () => hoje);
  });

  tearDown(() => db.close());

  Future<int> pedido(int cliente, String titulo, StatusPedido status) =>
      repo.salvarPedido(Pedido(clienteId: cliente, titulo: titulo, status: status, dataPedido: hoje, dataEntrega: hoje + 5));

  test('banco novo tem a versão e as tabelas da versão Kotlin (Room)', () async {
    expect(await db.getVersion(), 1);
    final tabelas = (await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'")).map((r) => r['name']).toSet();
    expect(tabelas, containsAll(['cliente', 'material', 'pedido', 'pedido_material', 'pagamento', 'room_master_table']));
  });

  // Critério 2
  test('lista de compras só traz não comprados de pedidos aprovados ou em produção', () async {
    final c = await repo.salvarCliente(const Cliente(nome: 'Ana'));
    final aprovado = await pedido(c, 'Vestido', StatusPedido.APROVADO);
    final producao = await pedido(c, 'Saia', StatusPedido.EM_PRODUCAO);
    final orcamento = await pedido(c, 'Top', StatusPedido.ORCAMENTO);
    final pronto = await pedido(c, 'Bolsa', StatusPedido.PRONTO);
    final m1 = await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: aprovado, descricao: 'Linha marrom', quantidade: 3, custoUnitarioCentavos: 1500));
    await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: aprovado, descricao: 'Já comprada', custoUnitarioCentavos: 100, comprado: true));
    await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: producao, descricao: 'Botões', custoUnitarioCentavos: 500));
    await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: orcamento, descricao: 'Linha do orçamento', custoUnitarioCentavos: 100));
    await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: pronto, descricao: 'Linha da bolsa', custoUnitarioCentavos: 100));

    expect((await repo.listaDeCompras()).map((i) => i.descricao).toSet(), {'Linha marrom', 'Botões'});
    final item = (await repo.listaDeCompras()).firstWhere((i) => i.descricao == 'Linha marrom');
    expect((item.cliente, item.titulo, item.quantidade), ('Ana', 'Vestido', 3.0));

    await repo.marcarComprado(m1, true);
    expect((await repo.listaDeCompras()).map((i) => i.descricao), ['Botões']);
  });

  // Critério 3
  test('mudar custo do catálogo não altera pedido já registrado', () async {
    final c = await repo.salvarCliente(const Cliente(nome: 'Bia'));
    final matId = await repo.salvarMaterial(const MaterialCatalogo(nome: 'Linha Anne', cor: 'Marrom', custoUnitarioCentavos: 1500));
    final p = await pedido(c, 'Vestido', StatusPedido.APROVADO);
    await repo.adicionarDoCatalogo(p, (await repo.material(matId))!, 2);
    await repo.salvarPedido((await repo.pedido(p))!.pedido.copiar(maoDeObraCentavos: 18000));
    final antes = (await repo.pedido(p))!.resumo;

    final m = (await repo.material(matId))!;
    await repo.salvarMaterial(MaterialCatalogo(id: m.id, nome: m.nome, cor: m.cor, custoUnitarioCentavos: 9999));

    final depois = (await repo.pedido(p))!.resumo;
    expect(antes.materialCentavos, 3000);
    expect(depois, antes);
    expect((await repo.pedido(p))!.materiais.single.descricao, 'Linha Anne · Marrom');
  });

  test('marcar entregue registra a data e voltar o status limpa', () async {
    final c = await repo.salvarCliente(const Cliente(nome: 'Cris'));
    final p = await pedido(c, 'Vestido', StatusPedido.PRONTO);
    await repo.salvarPedido((await repo.pedido(p))!.pedido.copiar(status: StatusPedido.ENTREGUE));
    expect((await repo.pedido(p))!.pedido.entregueEm, hoje);
    await repo.salvarPedido((await repo.pedido(p))!.pedido.copiar(status: StatusPedido.PRONTO));
    expect((await repo.pedido(p))!.pedido.entregueEm, isNull);
  });

  test('cliente com pedidos não pode ser excluída e excluir pedido apaga materiais e pagamentos', () async {
    final c = await repo.salvarCliente(const Cliente(nome: 'Duda'));
    final p = await pedido(c, 'Vestido', StatusPedido.APROVADO);
    await repo.salvarPedidoMaterial(PedidoMaterial(pedidoId: p, descricao: 'Linha', custoUnitarioCentavos: 100));
    await repo.salvarPagamento(Pagamento(pedidoId: p, valorCentavos: 500, data: hoje));
    expect(await repo.excluirCliente((await repo.cliente(c))!), isFalse);
    await repo.excluirPedido(p);
    expect(await db.query('pedido_material'), isEmpty);
    expect(await db.query('pagamento'), isEmpty);
    expect(await repo.excluirCliente((await repo.cliente(c))!), isTrue);
  });

  test('pedidos vêm ordenados por entrega (sem data por último) e com cliente, materiais e pagamentos', () async {
    final c = await repo.salvarCliente(const Cliente(nome: 'Eva', telefone: '41 99999-8888'));
    final semData = await repo.salvarPedido(Pedido(clienteId: c, titulo: 'Sem data', dataPedido: hoje));
    final depois = await repo.salvarPedido(Pedido(clienteId: c, titulo: 'Depois', dataPedido: hoje, dataEntrega: hoje + 9));
    final antes = await repo.salvarPedido(Pedido(clienteId: c, titulo: 'Antes', dataPedido: hoje, dataEntrega: hoje + 1));
    await repo.salvarPagamento(Pagamento(pedidoId: antes, valorCentavos: 700, data: hoje, forma: 'Dinheiro'));
    final todos = await repo.pedidos();
    expect(todos.map((p) => p.pedido.id), [antes, depois, semData]);
    expect(todos.first.cliente.telefone, '41 99999-8888');
    expect(todos.first.pagamentos.single.forma, 'Dinheiro');
    expect(todos.first.resumo.pagoCentavos, 700);
  });
}

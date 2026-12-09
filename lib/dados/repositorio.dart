import 'package:sqflite/sqflite.dart';

import '../dominio/dia.dart';
import '../dominio/status.dart';
import 'entidades.dart';

/// Leituras e escritas do ateliê, com as regras que não cabem num simples INSERT/UPDATE.
class Repositorio {
  Repositorio(this.db, {int Function()? hoje}) : _hoje = hoje ?? diaDeHoje;

  final Database db;
  final int Function() _hoje;

  Future<int> _salvar(String tabela, int id, Map<String, Object?> valores) async {
    if (id == 0) return db.insert(tabela, valores);
    final n = await db.update(tabela, valores, where: 'id = ?', whereArgs: [id]);
    if (n == 0) return db.insert(tabela, valores); // upsert, como o @Upsert do Room
    return id;
  }

  // Clientes
  Future<List<Cliente>> clientes() async =>
      (await db.query('cliente', orderBy: 'nome COLLATE NOCASE')).map(Cliente.doBanco).toList();

  Future<Cliente?> cliente(int id) async {
    final l = await db.query('cliente', where: 'id = ?', whereArgs: [id]);
    return l.isEmpty ? null : Cliente.doBanco(l.first);
  }

  Future<int> salvarCliente(Cliente c) => _salvar('cliente', c.id, c.paraBanco());

  /// Exclui a cliente só se ela não tiver pedidos (para não perder histórico).
  Future<bool> excluirCliente(Cliente c) async {
    final n = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM pedido WHERE cliente_id = ?', [c.id])) ?? 0;
    if (n > 0) return false;
    await db.delete('cliente', where: 'id = ?', whereArgs: [c.id]);
    return true;
  }

  // Materiais
  Future<List<MaterialCatalogo>> materiais() async =>
      (await db.query('material', orderBy: 'nome COLLATE NOCASE')).map(MaterialCatalogo.doBanco).toList();

  Future<MaterialCatalogo?> material(int id) async {
    final l = await db.query('material', where: 'id = ?', whereArgs: [id]);
    return l.isEmpty ? null : MaterialCatalogo.doBanco(l.first);
  }

  Future<int> salvarMaterial(MaterialCatalogo m) => _salvar('material', m.id, m.paraBanco());

  Future<void> excluirMaterial(MaterialCatalogo m) => db.delete('material', where: 'id = ?', whereArgs: [m.id]);

  // Pedidos
  Future<List<PedidoCompleto>> pedidos({int? id}) async {
    final linhas = await db.query(
      'pedido',
      where: id == null ? null : 'id = ?',
      whereArgs: id == null ? null : [id],
      orderBy: 'CASE WHEN data_entrega IS NULL THEN 1 ELSE 0 END, data_entrega, id DESC',
    );
    if (linhas.isEmpty) return [];
    final pedidos = linhas.map(Pedido.doBanco).toList();
    final filtro = id == null ? '' : ' WHERE pedido_id = $id';
    final clientes = {for (final c in await this.clientes()) c.id: c};
    final materiais = <int, List<PedidoMaterial>>{};
    for (final m in (await db.rawQuery('SELECT * FROM pedido_material$filtro ORDER BY id')).map(PedidoMaterial.doBanco)) {
      materiais.putIfAbsent(m.pedidoId, () => []).add(m);
    }
    final pagamentos = <int, List<Pagamento>>{};
    for (final p in (await db.rawQuery('SELECT * FROM pagamento$filtro ORDER BY id')).map(Pagamento.doBanco)) {
      pagamentos.putIfAbsent(p.pedidoId, () => []).add(p);
    }
    return [
      for (final p in pedidos)
        PedidoCompleto(
          pedido: p,
          cliente: clientes[p.clienteId] ?? Cliente(id: p.clienteId, nome: '?'),
          materiais: materiais[p.id] ?? const [],
          pagamentos: pagamentos[p.id] ?? const [],
        ),
    ];
  }

  Future<PedidoCompleto?> pedido(int id) async {
    final l = await pedidos(id: id);
    return l.isEmpty ? null : l.first;
  }

  /// Salva o pedido. Marcar "Entregue" registra a data de hoje; voltar para outro status limpa a data.
  Future<int> salvarPedido(Pedido p) {
    var ajustado = p;
    if (p.status == StatusPedido.ENTREGUE && p.entregueEm == null) {
      ajustado = p.copiar(entregueEm: () => _hoje());
    } else if (p.status != StatusPedido.ENTREGUE && p.entregueEm != null) {
      ajustado = p.copiar(entregueEm: () => null);
    }
    return _salvar('pedido', ajustado.id, ajustado.paraBanco());
  }

  Future<void> excluirPedido(int id) => db.delete('pedido', where: 'id = ?', whereArgs: [id]);

  /// Adiciona ao pedido um material do catálogo, copiando nome, unidade e custo atuais.
  Future<int> adicionarDoCatalogo(int pedidoId, MaterialCatalogo material, double quantidade) => salvarPedidoMaterial(
        PedidoMaterial(
          pedidoId: pedidoId,
          materialId: material.id,
          descricao: material.descricaoCompleta,
          quantidade: quantidade,
          unidade: material.unidade,
          custoUnitarioCentavos: material.custoUnitarioCentavos,
        ),
      );

  Future<int> salvarPedidoMaterial(PedidoMaterial pm) => _salvar('pedido_material', pm.id, pm.paraBanco());

  Future<void> excluirPedidoMaterial(int id) => db.delete('pedido_material', where: 'id = ?', whereArgs: [id]);

  Future<void> marcarComprado(int id, bool comprado) =>
      db.update('pedido_material', {'comprado': comprado ? 1 : 0}, where: 'id = ?', whereArgs: [id]);

  Future<int> salvarPagamento(Pagamento p) => _salvar('pagamento', p.id, p.paraBanco());

  Future<void> excluirPagamento(int id) => db.delete('pagamento', where: 'id = ?', whereArgs: [id]);

  /// Materiais ainda não comprados de pedidos aprovados ou em produção.
  Future<List<ItemCompra>> listaDeCompras() async => (await db.rawQuery('''
        SELECT pm.id, pm.pedido_id, p.titulo, c.nome AS cliente, pm.descricao, pm.quantidade, pm.unidade,
               pm.custo_unitario_centavos, p.data_entrega
        FROM pedido_material pm
        JOIN pedido p ON p.id = pm.pedido_id
        JOIN cliente c ON c.id = p.cliente_id
        WHERE pm.comprado = 0 AND p.status IN ('APROVADO', 'EM_PRODUCAO')
        ORDER BY CASE WHEN p.data_entrega IS NULL THEN 1 ELSE 0 END, p.data_entrega, pm.id
      ''')).map(ItemCompra.doBanco).toList();
}

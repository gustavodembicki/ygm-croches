import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ygm_croches/dados/banco.dart';
import 'package:ygm_croches/dados/repositorio.dart';
import 'package:ygm_croches/dominio/status.dart';

/// Banco criado como o Room da versão Kotlin cria: esquema do 1.json, room_master_table,
/// user_version = 1, modo WAL e dados gravados com os tipos do Room (boolean 0/1, enum por nome,
/// datas em epochDay). A versão Flutter precisa abrir esse arquivo sem recriar nada e ler tudo.
const _sqlRoom = [
  'CREATE TABLE IF NOT EXISTS `cliente` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `nome` TEXT NOT NULL, `telefone` TEXT NOT NULL, `medidas` TEXT NOT NULL, `observacoes` TEXT NOT NULL)',
  'CREATE TABLE IF NOT EXISTS `material` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `nome` TEXT NOT NULL, `marca` TEXT NOT NULL, `cor` TEXT NOT NULL, `unidade` TEXT NOT NULL, `custo_unitario_centavos` INTEGER NOT NULL, `quantidade_sobra` REAL NOT NULL, `observacoes` TEXT NOT NULL)',
  'CREATE TABLE IF NOT EXISTS `pedido` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `cliente_id` INTEGER NOT NULL, `titulo` TEXT NOT NULL, `descricao` TEXT NOT NULL, `status` TEXT NOT NULL, `data_pedido` INTEGER NOT NULL, `data_entrega` INTEGER, `entregue_em` INTEGER, `mao_de_obra_centavos` INTEGER NOT NULL, `observacoes` TEXT NOT NULL, FOREIGN KEY(`cliente_id`) REFERENCES `cliente`(`id`) ON UPDATE NO ACTION ON DELETE RESTRICT )',
  'CREATE TABLE IF NOT EXISTS `pedido_material` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `pedido_id` INTEGER NOT NULL, `material_id` INTEGER, `descricao` TEXT NOT NULL, `quantidade` REAL NOT NULL, `unidade` TEXT NOT NULL, `custo_unitario_centavos` INTEGER NOT NULL, `comprado` INTEGER NOT NULL, FOREIGN KEY(`pedido_id`) REFERENCES `pedido`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )',
  'CREATE TABLE IF NOT EXISTS `pagamento` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `pedido_id` INTEGER NOT NULL, `valor_centavos` INTEGER NOT NULL, `data` INTEGER NOT NULL, `forma` TEXT NOT NULL, FOREIGN KEY(`pedido_id`) REFERENCES `pedido`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )',
  'CREATE TABLE IF NOT EXISTS room_master_table (id INTEGER PRIMARY KEY,identity_hash TEXT)',
  "INSERT OR REPLACE INTO room_master_table (id,identity_hash) VALUES(42, '3a493fc9bad7cc676aa53146bb88dc4c')",
];

void main() {
  test('abre o banco da versão Kotlin (Room) sem perder dados', () async {
    sqfliteFfiInit();
    final caminho = '${(await Directory.systemTemp.createTemp('ygm-room-')).path}/${Banco.nome}';
    final room = await databaseFactoryFfi.openDatabase(caminho);
    await room.rawQuery('PRAGMA journal_mode=WAL');
    for (final sql in _sqlRoom) {
      await room.execute(sql);
    }
    await room.execute("INSERT INTO cliente VALUES (1, 'Ana Souza', '41 99999-8888', 'Busto 92', '')");
    await room.execute("INSERT INTO pedido VALUES (7, 1, 'Vestido', 'Ponto pipoca', 'EM_PRODUCAO', 20790, 20797, NULL, 18000, '')");
    await room.execute("INSERT INTO pedido_material VALUES (3, 7, NULL, 'Linha Anne', 2.0, 'novelo', 1500, 1)");
    await room.execute("INSERT INTO pagamento VALUES (1, 7, 10000, 20790, 'Pix')");
    await room.setVersion(1);
    await room.close(); // sem checkpoint manual: parte dos dados pode estar no arquivo -wal, como no celular

    final db = await Banco.abrir(fabrica: databaseFactoryFfi, caminho: caminho);
    final p = (await Repositorio(db).pedido(7))!;
    expect(p.cliente.nome, 'Ana Souza');
    expect(p.pedido.status, StatusPedido.EM_PRODUCAO);
    expect((p.pedido.dataPedido, p.pedido.dataEntrega, p.pedido.entregueEm), (20790, 20797, null));
    expect(p.materiais.single.comprado, isTrue);
    expect(p.resumo.totalCentavos, 21000);
    expect(p.resumo.aReceberCentavos, 11000);
    expect(await db.getVersion(), 1);
    // As chaves estrangeiras continuam valendo como no Room.
    await expectLater(db.delete('cliente', where: 'id = 1'), throwsA(isA<DatabaseException>()));
    await db.close();
  });
}

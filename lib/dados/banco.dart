import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Banco SQLite do ateliê. O arquivo, as tabelas e a versão (1) são EXATAMENTE os da versão Kotlin
/// (Room): ao atualizar o app por cima, o Flutter abre o mesmo `ygm-croches.db` e nada se perde.
///
/// Mudou o esquema? Suba [versao], escreva a migração em `onUpgrade` e um teste de migração
/// ANTES de publicar: a atualização mantém o banco existente.
abstract final class Banco {
  static const nome = 'ygm-croches.db';
  static const versao = 1;
  static const tabelas = {'cliente', 'material', 'pedido', 'pedido_material', 'pagamento'};

  /// Esquema idêntico ao gerado pelo Room (app/schemas/.../1.json da versão Kotlin).
  static const esquema = [
    'CREATE TABLE IF NOT EXISTS `cliente` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `nome` TEXT NOT NULL, `telefone` TEXT NOT NULL, `medidas` TEXT NOT NULL, `observacoes` TEXT NOT NULL)',
    'CREATE TABLE IF NOT EXISTS `material` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `nome` TEXT NOT NULL, `marca` TEXT NOT NULL, `cor` TEXT NOT NULL, `unidade` TEXT NOT NULL, `custo_unitario_centavos` INTEGER NOT NULL, `quantidade_sobra` REAL NOT NULL, `observacoes` TEXT NOT NULL)',
    'CREATE TABLE IF NOT EXISTS `pedido` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `cliente_id` INTEGER NOT NULL, `titulo` TEXT NOT NULL, `descricao` TEXT NOT NULL, `status` TEXT NOT NULL, `data_pedido` INTEGER NOT NULL, `data_entrega` INTEGER, `entregue_em` INTEGER, `mao_de_obra_centavos` INTEGER NOT NULL, `observacoes` TEXT NOT NULL, FOREIGN KEY(`cliente_id`) REFERENCES `cliente`(`id`) ON UPDATE NO ACTION ON DELETE RESTRICT )',
    'CREATE INDEX IF NOT EXISTS `index_pedido_cliente_id` ON `pedido` (`cliente_id`)',
    'CREATE INDEX IF NOT EXISTS `index_pedido_status` ON `pedido` (`status`)',
    'CREATE INDEX IF NOT EXISTS `index_pedido_data_entrega` ON `pedido` (`data_entrega`)',
    'CREATE TABLE IF NOT EXISTS `pedido_material` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `pedido_id` INTEGER NOT NULL, `material_id` INTEGER, `descricao` TEXT NOT NULL, `quantidade` REAL NOT NULL, `unidade` TEXT NOT NULL, `custo_unitario_centavos` INTEGER NOT NULL, `comprado` INTEGER NOT NULL, FOREIGN KEY(`pedido_id`) REFERENCES `pedido`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )',
    'CREATE INDEX IF NOT EXISTS `index_pedido_material_pedido_id` ON `pedido_material` (`pedido_id`)',
    'CREATE TABLE IF NOT EXISTS `pagamento` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `pedido_id` INTEGER NOT NULL, `valor_centavos` INTEGER NOT NULL, `data` INTEGER NOT NULL, `forma` TEXT NOT NULL, FOREIGN KEY(`pedido_id`) REFERENCES `pedido`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )',
    'CREATE INDEX IF NOT EXISTS `index_pagamento_pedido_id` ON `pagamento` (`pedido_id`)',
    // Mantido para que um backup feito aqui ainda abra na versão Kotlin (o Room confere este hash).
    'CREATE TABLE IF NOT EXISTS room_master_table (id INTEGER PRIMARY KEY,identity_hash TEXT)',
    "INSERT OR REPLACE INTO room_master_table (id,identity_hash) VALUES(42, '3a493fc9bad7cc676aa53146bb88dc4c')",
  ];

  static OpenDatabaseOptions opcoes() => OpenDatabaseOptions(
        version: versao,
        // Como o Room: chaves estrangeiras ligadas (excluir pedido apaga materiais e pagamentos;
        // cliente com pedidos não pode ser apagada).
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          for (final sql in esquema) {
            await db.execute(sql);
          }
        },
      );

  static Future<String> caminho([DatabaseFactory? fabrica]) async =>
      p.join(await (fabrica ?? databaseFactory).getDatabasesPath(), nome);

  static Future<Database> abrir({DatabaseFactory? fabrica, String? caminho}) async {
    final f = fabrica ?? databaseFactory;
    return f.openDatabase(caminho ?? await Banco.caminho(f), options: opcoes());
  }
}

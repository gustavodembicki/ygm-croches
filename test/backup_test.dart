import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ygm_croches/dados/banco.dart';
import 'package:ygm_croches/dados/entidades.dart';
import 'package:ygm_croches/dados/repositorio.dart';
import 'package:ygm_croches/ui/loja.dart';

import 'apoio.dart';

// Critério 5: backup exportado e restaurado devolve os mesmos dados; arquivo inválido é recusado sem apagar nada.
void main() {
  late Loja loja;
  late String caminho;
  late String temp;

  setUp(() async {
    final (db, c) = await bancoDeTeste();
    caminho = c;
    temp = (await Directory.systemTemp.createTemp('ygm-restaurar-')).path;
    loja = Loja(Repositorio(db), caminhoBanco: caminho, fabrica: databaseFactoryFfi);
    await loja.alterar((r) => r.salvarCliente(const Cliente(nome: 'Ana', telefone: '41 99999-8888')));
  });

  tearDown(() => loja.repo.db.close());

  test('exporta e restaura os mesmos dados', () async {
    final backup = await loja.exportarBackup();
    expect(String.fromCharCodes(backup.sublist(0, 15)), 'SQLite format 3');

    await loja.alterar((r) => r.salvarCliente(const Cliente(nome: 'Bia')));
    expect(loja.clientes.map((c) => c.nome), ['Ana', 'Bia']);

    expect(await loja.restaurarBackup(backup, temp), isNull);
    expect(loja.clientes.map((c) => c.nome), ['Ana']);
    expect(loja.clientes.single.telefone, '41 99999-8888');
    // O banco reaberto continua gravável.
    await loja.alterar((r) => r.salvarCliente(const Cliente(nome: 'Cris')));
    expect(loja.clientes, hasLength(2));
  });

  test('recusa arquivo que não é SQLite sem mexer nos dados', () async {
    final motivo = await loja.restaurarBackup(Uint8List.fromList('não sou um banco'.codeUnits), temp);
    expect(motivo, 'O arquivo escolhido não é um backup do YGM Croches.');
    expect(loja.clientes.map((c) => c.nome), ['Ana']);
    expect(loja.repo.db.isOpen, isTrue);
  });

  test('recusa SQLite de outro app e backup de versão mais nova', () async {
    final outro = '$temp/outro.db';
    final db = await databaseFactoryFfi.openDatabase(outro,
        options: OpenDatabaseOptions(version: 1, onCreate: (db, _) => db.execute('CREATE TABLE x (id INTEGER)')));
    await db.close();
    expect(await loja.restaurarBackup(await File(outro).readAsBytes(), temp), 'O arquivo escolhido não é um backup do YGM Croches.');

    final novo = '$temp/novo.db';
    final opcoes = Banco.opcoes();
    final dbNovo = await databaseFactoryFfi.openDatabase(novo,
        options: OpenDatabaseOptions(version: 2, onCreate: opcoes.onCreate, onConfigure: opcoes.onConfigure));
    await dbNovo.close();
    expect(await loja.restaurarBackup(await File(novo).readAsBytes(), temp),
        'Este backup é de uma versão mais nova do app. Atualize o app primeiro.');
    expect(loja.clientes.map((c) => c.nome), ['Ana']);
  });
}

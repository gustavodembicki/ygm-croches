import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ygm_croches/dados/banco.dart';

/// Banco real (SQLite via FFI) num arquivo temporário, com o mesmo esquema do app.
Future<(Database, String)> bancoDeTeste() async {
  sqfliteFfiInit();
  final pasta = await Directory.systemTemp.createTemp('ygm-teste-');
  final caminho = '${pasta.path}/${Banco.nome}';
  return (await Banco.abrir(fabrica: databaseFactoryFfi, caminho: caminho), caminho);
}

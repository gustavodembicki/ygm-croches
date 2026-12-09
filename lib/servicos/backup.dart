import 'dart:io';
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../dados/banco.dart';

/// Backup = cópia do arquivo `ygm-croches.db` (o mesmo formato da versão Kotlin: backups antigos
/// continuam valendo).
abstract final class Backup {
  static const _naoEBackup = 'O arquivo escolhido não é um backup do YGM Croches.';

  /// Cópia consistente do banco aberto em [db] (arquivo em [caminho]).
  static Future<Uint8List> exportar(Database db, String caminho) async {
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
    return File(caminho).readAsBytes();
  }

  /// Motivo da recusa, ou `null` se o arquivo é um backup válido.
  static Future<String?> validar(String arquivo, DatabaseFactory fabrica) async {
    final f = File(arquivo);
    final cabecalho = <int>[];
    await for (final parte in f.openRead(0, 16)) {
      cabecalho.addAll(parte);
    }
    if (cabecalho.length < 16 || String.fromCharCodes(cabecalho.sublist(0, 15)) != 'SQLite format 3') return _naoEBackup;
    Database? db;
    try {
      db = await fabrica.openDatabase(arquivo, options: OpenDatabaseOptions(readOnly: true, singleInstance: false));
      final tabelas = (await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'")).map((r) => r['name']).toSet();
      if (!tabelas.containsAll(Banco.tabelas)) return _naoEBackup;
      if (await db.getVersion() > Banco.versao) return 'Este backup é de uma versão mais nova do app. Atualize o app primeiro.';
      return null;
    } catch (_) {
      return 'Não foi possível ler o arquivo de backup.';
    } finally {
      await db?.close();
    }
  }

  /// Substitui o banco em [destino] pelo backup em [bytes]. O arquivo é validado antes: se for
  /// inválido, nada é alterado e o motivo é devolvido. [fecharAtual] fecha o banco em uso antes da troca.
  static Future<String?> restaurar({
    required Uint8List bytes,
    required String destino,
    required String pastaTemporaria,
    required DatabaseFactory fabrica,
    required Future<void> Function() fecharAtual,
  }) async {
    final temp = File('$pastaTemporaria${Platform.pathSeparator}restaurar.db');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      final motivo = await validar(temp.path, fabrica);
      if (motivo != null) return motivo;
      await fecharAtual();
      for (final extra in ['-wal', '-shm', '-journal']) {
        final f = File('$destino$extra');
        if (await f.exists()) await f.delete();
      }
      await temp.copy(destino);
      return null;
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }
}

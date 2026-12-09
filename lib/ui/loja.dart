import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart';

import '../dados/banco.dart';
import '../dados/entidades.dart';
import '../dados/repositorio.dart';
import '../servicos/backup.dart';

/// Estado do app: os dados lidos do banco. Toda escrita passa por [alterar], que recarrega as
/// listas e avisa as telas.
class Loja extends ChangeNotifier {
  Loja(this._repo, {this.caminhoBanco, DatabaseFactory? fabrica}) : _fabrica = fabrica; // ignore: prefer_initializing_formals

  Repositorio _repo;
  final String? caminhoBanco;
  final DatabaseFactory? _fabrica;

  Repositorio get repo => _repo;

  List<Cliente> clientes = const [];
  List<MaterialCatalogo> materiais = const [];
  List<PedidoCompleto> pedidos = const [];
  List<ItemCompra> compras = const [];

  Future<void> recarregar() async {
    clientes = await _repo.clientes();
    materiais = await _repo.materiais();
    pedidos = await _repo.pedidos();
    compras = await _repo.listaDeCompras();
    notifyListeners();
  }

  Future<T> alterar<T>(Future<T> Function(Repositorio r) acao) async {
    final r = await acao(_repo);
    await recarregar();
    return r;
  }

  PedidoCompleto? pedido(int id) {
    for (final p in pedidos) {
      if (p.pedido.id == id) return p;
    }
    return null;
  }

  Cliente? cliente(int id) {
    for (final c in clientes) {
      if (c.id == id) return c;
    }
    return null;
  }

  MaterialCatalogo? material(int id) {
    for (final m in materiais) {
      if (m.id == id) return m;
    }
    return null;
  }

  DatabaseFactory get _f => _fabrica ?? databaseFactory;

  Future<String> _caminho() async => caminhoBanco ?? await Banco.caminho(_f);

  Future<Uint8List> exportarBackup() async => Backup.exportar(_repo.db, await _caminho());

  /// Troca os dados pelos do backup. Devolve o motivo da recusa, ou `null` se deu certo.
  Future<String?> restaurarBackup(Uint8List bytes, String pastaTemporaria) async {
    final destino = await _caminho();
    final motivo = await Backup.restaurar(
      bytes: bytes,
      destino: destino,
      pastaTemporaria: pastaTemporaria,
      fabrica: _f,
      fecharAtual: () => _repo.db.close(),
    );
    if (_repo.db.isOpen) return motivo;
    // Reabre o banco (o antigo, se a troca falhou depois de fechar; o restaurado, se deu certo).
    _repo = Repositorio(await Banco.abrir(fabrica: _f, caminho: destino));
    await recarregar();
    return motivo;
  }
}

class LojaScope extends InheritedNotifier<Loja> {
  const LojaScope({super.key, required Loja loja, required super.child}) : super(notifier: loja);

  /// Lê a loja e reconstrói o widget quando os dados mudam.
  static Loja of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LojaScope>()!.notifier!;

  /// Lê a loja sem se inscrever (para ações em callbacks).
  static Loja ler(BuildContext context) => context.getInheritedWidgetOfExactType<LojaScope>()!.notifier!;
}

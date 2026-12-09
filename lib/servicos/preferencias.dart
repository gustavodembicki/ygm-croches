import 'package:shared_preferences/shared_preferences.dart';

import 'plataforma.dart';

abstract final class Preferencias {
  static const _dias = 'dias_lembrete';
  static const _ultimaVerificacao = 'ultima_verificacao_atualizacao';
  static const diasPadrao = 2;

  static Future<SharedPreferences> _prefs({bool recarregar = false}) async {
    final p = await SharedPreferences.getInstance();
    if (recarregar) await p.reload(); // a tarefa em segundo plano roda em outro isolate
    return p;
  }

  static Future<int> diasLembrete({bool recarregar = false}) async =>
      (await _prefs(recarregar: recarregar)).getInt(_dias) ?? diasPadrao;

  static Future<void> definirDiasLembrete(int dias) async => (await _prefs()).setInt(_dias, dias);

  static Future<int> ultimaVerificacao() async => (await _prefs()).getInt(_ultimaVerificacao) ?? 0;

  static Future<void> definirUltimaVerificacao(int ms) async => (await _prefs()).setInt(_ultimaVerificacao, ms);

  /// Traz a configuração de lembrete da versão Kotlin do app (uma vez).
  static Future<void> migrarDaVersaoKotlin(Plataforma plataforma) async {
    final p = await _prefs();
    if (p.containsKey(_dias)) return;
    final antigo = await plataforma.diasLembreteAntigo();
    if (antigo >= 0) await p.setInt(_dias, antigo);
  }
}

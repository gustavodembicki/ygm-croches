import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import '../dados/banco.dart';
import '../dados/repositorio.dart';
import '../dominio/dia.dart';
import '../dominio/painel.dart';
import 'preferencias.dart';

abstract final class Notificacoes {
  static const canal = 'entregas';
  static const id = 1001;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _iniciado = false;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> iniciar() async {
    if (_iniciado) return;
    await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notificacao')));
    await _android?.createNotificationChannel(const AndroidNotificationChannel(
      canal,
      'Entregas',
      description: 'Lembretes de pedidos com entrega próxima ou atrasada',
      importance: Importance.defaultImportance,
    ));
    _iniciado = true;
  }

  /// Android 13+: pede a permissão de notificações.
  static Future<void> pedirPermissao() async {
    await iniciar();
    await _android?.requestNotificationsPermission();
  }

  static Future<void> mostrar(List<String> linhas) async {
    if (linhas.isEmpty) return;
    await iniciar();
    final titulo = linhas.length == 1 ? '1 pedido pede atenção' : '${linhas.length} pedidos pedem atenção';
    await _plugin.show(
      id: id,
      title: titulo,
      body: linhas.first,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          canal,
          'Entregas',
          channelDescription: 'Lembretes de pedidos com entrega próxima ou atrasada',
          styleInformation: InboxStyleInformation(linhas.take(6).toList()),
        ),
      ),
    );
  }
}

/// Verifica os pedidos e mostra a notificação, se houver o que lembrar.
Future<void> verificarLembretes(Repositorio repo, {int? hoje, int? dias}) async {
  final dia = hoje ?? diaDeHoje();
  final pedidos = (await repo.pedidos()).map((p) => p.paraPainel()).toList();
  final selecionados = selecionarLembretes(pedidos, dia, dias ?? await Preferencias.diasLembrete(recarregar: true));
  await Notificacoes.mostrar([for (final p in selecionados) textoLembrete(p, dia)]);
}

/// Ponto de entrada da tarefa diária em segundo plano (WorkManager).
@pragma('vm:entry-point')
void despachanteTarefas() {
  Workmanager().executeTask((tarefa, dados) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final db = await Banco.abrir();
      await verificarLembretes(Repositorio(db));
      return true;
    } catch (e) {
      debugPrint('Lembrete falhou: $e');
      return false;
    }
  });
}

abstract final class Lembretes {
  static const _tarefa = 'lembrete-entregas-diario';

  /// Nome usado pela versão Kotlin (trabalho de uma classe que não existe mais: é cancelado).
  static const _tarefaKotlin = 'lembrete-entregas';

  /// Agenda a checagem diária por volta das 8h.
  static Future<void> agendar() async {
    await Workmanager().initialize(despachanteTarefas);
    await Workmanager().cancelByUniqueName(_tarefaKotlin);
    final agora = DateTime.now();
    var alvo = DateTime(agora.year, agora.month, agora.day, 8);
    if (!alvo.isAfter(agora)) alvo = alvo.add(const Duration(days: 1));
    await Workmanager().registerPeriodicTask(
      _tarefa,
      _tarefa,
      frequency: const Duration(days: 1),
      initialDelay: alvo.difference(agora),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }
}

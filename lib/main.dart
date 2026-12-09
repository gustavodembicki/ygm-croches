
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'dados/banco.dart';
import 'dados/repositorio.dart';
import 'servicos/atualizador.dart';
import 'servicos/lembretes.dart';
import 'servicos/plataforma.dart';
import 'servicos/preferencias.dart';
import 'ui/app.dart';
import 'ui/atualizacao_ui.dart';
import 'ui/loja.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final loja = Loja(Repositorio(await Banco.abrir()));
  await loja.recarregar();
  final atualizacao = ControleAtualizacao(Atualizador(pastaCache: getTemporaryDirectory));
  runApp(AppYgm(loja: loja, atualizacao: atualizacao));
  await _iniciarServicos(atualizacao);
}

/// Serviços que não podem impedir o app de abrir: cada um falha sozinho, em silêncio.
Future<void> _iniciarServicos(ControleAtualizacao atualizacao) async {
  Future<void> tentar(String nome, Future<void> Function() acao) async {
    try {
      await acao();
    } catch (e) {
      debugPrint('$nome falhou: $e');
    }
  }

  await tentar('preferências', () => Preferencias.migrarDaVersaoKotlin(const Plataforma()));
  await tentar('notificações', Notificacoes.pedirPermissao);
  await tentar('lembretes', Lembretes.agendar);
  await tentar('atualização', atualizacao.verificarAoAbrir);
}

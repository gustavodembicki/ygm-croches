import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../dominio/atualizacao.dart';
import '../servicos/atualizador.dart';
import '../servicos/plataforma.dart';
import '../servicos/preferencias.dart';
import 'componentes.dart';

sealed class EstadoAtualizacao {
  const EstadoAtualizacao();
}

class Parado extends EstadoAtualizacao {
  const Parado();
}

class Verificando extends EstadoAtualizacao {
  const Verificando(this.silencioso);
  final bool silencioso;
}

class EmDia extends EstadoAtualizacao {
  const EmDia(this.versao);
  final String versao;
}

class Disponivel extends EstadoAtualizacao {
  const Disponivel(this.versao);
  final VersaoPublicada versao;
}

class Baixando extends EstadoAtualizacao {
  const Baixando(this.versao, this.progresso);
  final VersaoPublicada versao;
  final double? progresso;
}

class Pronta extends EstadoAtualizacao {
  const Pronta(this.versao, this.apk, {this.faltaPermissao = false});
  final VersaoPublicada versao;
  final File apk;
  final bool faltaPermissao;
}

class Erro extends EstadoAtualizacao {
  const Erro(this.mensagem);
  final String mensagem;
}

/// Estado do fluxo de atualização (verificar → baixar → instalar).
class ControleAtualizacao extends ChangeNotifier {
  ControleAtualizacao(this.atualizador, {Plataforma? plataforma}) : plataforma = plataforma ?? atualizador.plataforma;

  final Atualizador atualizador;
  final Plataforma plataforma;
  EstadoAtualizacao _estado = const Parado();

  EstadoAtualizacao get estado => _estado;

  void _mudar(EstadoAtualizacao e) {
    _estado = e;
    notifyListeners();
  }

  static const _intervalo = Duration(hours: 12);

  /// Verificação silenciosa ao abrir o app, no máximo uma vez a cada 12 horas.
  Future<void> verificarAoAbrir() async {
    final agora = DateTime.now().millisecondsSinceEpoch;
    if (agora - await Preferencias.ultimaVerificacao() < _intervalo.inMilliseconds) return;
    await Preferencias.definirUltimaVerificacao(agora);
    await verificar(silencioso: true);
  }

  Future<void> verificar({bool silencioso = false}) async {
    if (_estado is Verificando || _estado is Baixando) return;
    _mudar(Verificando(silencioso));
    try {
      final instalada = await plataforma.versao();
      final v = await atualizador.verificar(instalada.versionCode);
      _mudar(v != null ? Disponivel(v) : (silencioso ? const Parado() : EmDia(instalada.versionName)));
    } catch (e) {
      _mudar(silencioso ? const Parado() : Erro(mensagem(e)));
    }
  }

  Future<void> baixar(VersaoPublicada v) async {
    if (_estado is Baixando) return;
    _mudar(Baixando(v, null));
    try {
      final apk = await atualizador.baixar(v, progresso: (p) => _mudar(Baixando(v, p)));
      _mudar(Pronta(v, apk));
    } catch (e) {
      _mudar(Erro(mensagem(e)));
    }
  }

  Future<void> instalar(Pronta p) async {
    try {
      if (!await plataforma.podeInstalar()) {
        _mudar(Pronta(p.versao, p.apk, faltaPermissao: true));
        await plataforma.abrirPermissaoInstalar();
        return;
      }
      await plataforma.instalar(p.apk.path);
      _mudar(const Parado());
    } catch (e) {
      _mudar(Erro(mensagem(e)));
    }
  }

  void fechar() {
    if (_estado is! Baixando) _mudar(const Parado());
  }

  static String mensagem(Object e) => switch (e) {
        SocketException() || TimeoutException() || HandshakeException() => 'Sem conexão com a internet. Tente de novo mais tarde.',
        ErroAtualizacao(:final mensagem) => mensagem,
        HttpException(:final message) => message,
        _ => 'Não foi possível verificar atualizações.',
      };
}

class AtualizacaoScope extends InheritedWidget {
  const AtualizacaoScope({super.key, required this.controle, required super.child});
  final ControleAtualizacao? controle;

  static ControleAtualizacao? of(BuildContext context) => context.getInheritedWidgetOfExactType<AtualizacaoScope>()?.controle;

  @override
  bool updateShouldNotify(AtualizacaoScope old) => old.controle != controle;
}

/// Seção "Atualizações" da tela de configurações.
class SecaoAtualizacao extends StatelessWidget {
  const SecaoAtualizacao({super.key, required this.controle, required this.versao});
  final ControleAtualizacao controle;
  final String versao;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controle,
        builder: (context, _) {
          final verificando = controle.estado is Verificando;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TituloSecao('Atualizações'),
              Text('${versao.isEmpty ? '' : 'Você está na versão $versao. '}O app verifica sozinho ao abrir, mas você pode conferir agora.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton(
                  onPressed: verificando ? null : () => controle.verificar(),
                  child: Text(verificando ? 'Verificando…' : 'Verificar atualização'),
                ),
              ),
            ],
          );
        },
      );
}

/// Diálogos do fluxo de atualização por cima de todo o app; nada aparece na verificação silenciosa.
class CamadaAtualizacao extends StatelessWidget {
  const CamadaAtualizacao({super.key, required this.controle, required this.child});
  final ControleAtualizacao? controle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = controle;
    if (c == null) return child;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final dialogo = _dialogo(context, c);
        if (dialogo == null) return child;
        final baixando = c.estado is Baixando;
        return Stack(
          children: [
            child,
            ModalBarrier(color: Colors.black54, dismissible: !baixando, onDismiss: c.fechar),
            Center(child: dialogo),
          ],
        );
      },
    );
  }

  Widget? _dialogo(BuildContext context, ControleAtualizacao c) {
    final cinza = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return switch (c.estado) {
      Parado() || Verificando() => null,
      EmDia(:final versao) => _aviso('Tudo em dia ♡', 'Você já está com a versão mais nova ($versao).', c.fechar),
      Erro(:final mensagem) => _aviso('Atualização', mensagem, c.fechar),
      Disponivel(:final versao) => AlertDialog(
          title: Text('Nova versão ${versao.versionName}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (versao.notas.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(versao.notas)),
                  Text('Seus pedidos e clientes continuam no celular. Se quiser, faça um backup antes.', style: cinza),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: c.fechar, child: const Text('Depois')),
            TextButton(onPressed: () => c.baixar(versao), child: const Text('Atualizar')),
          ],
        ),
      Baixando(:final versao, :final progresso) => AlertDialog(
          title: Text('Baixando ${versao.versionName}…'),
          content: LinearProgressIndicator(value: progresso),
        ),
      final Pronta p => AlertDialog(
          title: const Text('Pronto para instalar'),
          content: Text(p.faltaPermissao
              ? 'Na tela que abriu, ative "Permitir desta fonte" para o YGM Croches, volte aqui e toque em Instalar.'
              : 'O Android vai perguntar se você quer atualizar o app. Toque em Atualizar/Instalar para confirmar.'),
          actions: [
            TextButton(onPressed: c.fechar, child: const Text('Depois')),
            TextButton(onPressed: () => c.instalar(p), child: const Text('Instalar')),
          ],
        ),
    };
  }

  Widget _aviso(String titulo, String texto, VoidCallback fechar) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [TextButton(onPressed: fechar, child: const Text('OK'))],
      );
}

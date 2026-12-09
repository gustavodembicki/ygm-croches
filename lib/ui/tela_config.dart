import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../dominio/dia.dart';
import '../servicos/lembretes.dart';
import '../servicos/plataforma.dart';
import '../servicos/preferencias.dart';
import 'atualizacao_ui.dart';
import 'componentes.dart';
import 'loja.dart';
import 'tema.dart';

class TelaConfig extends StatefulWidget {
  const TelaConfig({super.key});

  @override
  State<TelaConfig> createState() => _TelaConfigState();
}

class _TelaConfigState extends State<TelaConfig> {
  int? _dias;
  var _versao = '';

  @override
  void initState() {
    super.initState();
    Preferencias.diasLembrete().then((d) {
      if (mounted) setState(() => _dias = d);
    });
  }

  var _iniciado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) return;
    _iniciado = true;
    (AtualizacaoScope.of(context)?.plataforma ?? const Plataforma()).versao().then((v) {
      if (mounted) setState(() => _versao = v.versionName);
    }, onError: (Object _) {});
  }

  Future<void> _mudarDias(int d) async {
    setState(() => _dias = d);
    await Preferencias.definirDiasLembrete(d);
  }

  Future<void> _exportar() async {
    try {
      final bytes = await LojaScope.ler(context).exportarBackup();
      final destino = await FilePicker.saveFile(fileName: 'ygm-croches-backup-${diaIso(diaDeHoje())}.db', bytes: bytes);
      if (destino != null && mounted) avisar(context, 'Backup salvo ♡');
    } catch (_) {
      if (mounted) avisar(context, 'Não foi possível salvar o backup');
    }
  }

  Future<void> _restaurar() async {
    final loja = LojaScope.ler(context);
    try {
      final arquivos = await FilePicker.pickFiles();
      if (arquivos.isEmpty || !mounted) return;
      final ok = await confirmar(
        context,
        titulo: 'Restaurar backup?',
        texto: 'Todos os dados atuais do app serão substituídos pelos do backup. Faça um backup dos dados atuais antes, se precisar.',
        acao: 'Restaurar',
      );
      if (!ok) return;
      final bytes = await arquivos.first.readAsBytes();
      final motivo = await loja.restaurarBackup(bytes, (await getTemporaryDirectory()).path);
      if (mounted) avisar(context, motivo ?? 'Backup restaurado');
    } catch (_) {
      if (mounted) avisar(context, 'Não foi possível ler o arquivo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cinza = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final dias = _dias ?? Preferencias.diasPadrao;
    final atualizacao = AtualizacaoScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const TituloSecao('Backup'),
          Text(
            'Os dados ficam só neste celular. Faça um backup toda semana e guarde no Google Drive ou mande para você mesma no WhatsApp.',
            style: cinza,
          ),
          Padding(padding: const EdgeInsets.only(top: 8), child: FilledButton(onPressed: _exportar, child: const Text('Exportar backup'))),
          OutlinedButton(onPressed: _restaurar, child: const Text('Restaurar backup')),
          const TituloSecao('Lembretes de entrega'),
          Text('Avisar quando faltarem até $dias dia(s) para a entrega (e quando estiver atrasado).', style: cinza),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                OutlinedButton(onPressed: dias > 0 ? () => _mudarDias(dias - 1) : null, child: const Text('−')),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('$dias dia(s)', style: Theme.of(context).textTheme.titleMedium),
                ),
                OutlinedButton(onPressed: dias < 14 ? () => _mudarDias(dias + 1) : null, child: const Text('+')),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () async {
              await Notificacoes.pedirPermissao();
              await Notificacoes.mostrar(['Teste: os lembretes estão funcionando ♡']);
            },
            child: const Text('Testar notificação'),
          ),
          if (atualizacao != null) SecaoAtualizacao(controle: atualizacao, versao: _versao),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(_versao.isEmpty ? 'YGM Croches' : 'YGM Croches · versão $_versao', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Cores.cremeSuave)),
          ),
        ],
      ),
    );
  }
}

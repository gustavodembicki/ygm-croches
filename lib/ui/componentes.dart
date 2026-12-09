import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../dominio/dia.dart';
import '../dominio/status.dart';
import 'tema.dart';

Color corStatus(StatusPedido s) => switch (s) {
      StatusPedido.ORCAMENTO => Cores.cremeSuave,
      StatusPedido.APROVADO => Cores.douradoClaro,
      StatusPedido.EM_PRODUCAO => Cores.dourado,
      StatusPedido.PRONTO => Cores.ok,
      StatusPedido.ENTREGUE => Cores.ok.withValues(alpha: 0.7),
      StatusPedido.CANCELADO => Cores.alerta,
    };

/// Quantidade sem ",0" quando é inteira (3 novelos; 0,5 metro).
String fmtQtd(double q) => q % 1 == 0 ? q.toInt().toString() : q.toString().replaceAll('.', ',');

double? lerQtd(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensagem)));
}

class CartaoOuro extends StatelessWidget {
  const CartaoOuro({super.key, required this.child, this.onTap, this.margem = const EdgeInsets.symmetric(vertical: 4)});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margem;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: margem,
      color: esquema.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: esquema.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(14), child: child)),
    );
  }
}

class TituloSecao extends StatelessWidget {
  const TituloSecao(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(texto.toUpperCase(), style: tema.textTheme.titleMedium?.copyWith(color: tema.colorScheme.primary)),
          Divider(height: 9, color: tema.colorScheme.outlineVariant),
        ],
      ),
    );
  }
}

class LinhaValor extends StatelessWidget {
  const LinhaValor(this.rotulo, this.valor, {super.key, this.destaque = false, this.cor});

  final String rotulo;
  final String valor;
  final bool destaque;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(rotulo, style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
          Text(
            valor,
            style: (destaque ? tema.textTheme.titleMedium : tema.textTheme.bodyLarge)
                ?.copyWith(color: cor ?? (destaque ? tema.colorScheme.primary : tema.colorScheme.onSurface)),
          ),
        ],
      ),
    );
  }
}

enum Teclado { texto, decimal, telefone }

class CampoTexto extends StatelessWidget {
  const CampoTexto(
    this.rotulo,
    this.controle, {
    super.key,
    this.teclado = Teclado.texto,
    this.linhas = 1,
    this.erro = false,
    this.aoMudar,
  });

  final String rotulo;
  final TextEditingController controle;
  final Teclado teclado;
  final int linhas;
  final bool erro;
  final ValueChanged<String>? aoMudar;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: TextField(
          controller: controle,
          onChanged: aoMudar,
          textCapitalization: teclado == Teclado.texto ? TextCapitalization.sentences : TextCapitalization.none,
          keyboardType: switch (teclado) {
            Teclado.texto => linhas > 1 ? TextInputType.multiline : TextInputType.text,
            Teclado.decimal => const TextInputType.numberWithOptions(decimal: true),
            Teclado.telefone => TextInputType.phone,
          },
          inputFormatters: teclado == Teclado.decimal ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,R$ ]'))] : null,
          minLines: linhas,
          maxLines: linhas == 1 ? 1 : null,
          decoration: InputDecoration(labelText: rotulo, errorText: erro ? 'Valor inválido' : null),
        ),
      );
}

class CampoData extends StatelessWidget {
  const CampoData(this.rotulo, this.dia, this.aoMudar, {super.key});

  final String rotulo;
  final int? dia;
  final ValueChanged<int?> aoMudar;

  Future<void> _escolher(BuildContext context) async {
    final atual = dia == null ? DateTime.now() : dataDoDia(dia!);
    final escolhida = await showDatePicker(
      context: context,
      initialDate: DateTime(atual.year, atual.month, atual.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (escolhida != null) aoMudar(diaDe(escolhida));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: InkWell(
          onTap: () => _escolher(context),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: rotulo,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dia != null) IconButton(tooltip: 'Limpar data', icon: const Icon(Icons.close), onPressed: () => aoMudar(null)),
                  IconButton(tooltip: 'Escolher data', icon: const Icon(Icons.event_outlined), onPressed: () => _escolher(context)),
                ],
              ),
            ),
            isEmpty: dia == null,
            child: Text(dia == null ? '' : diaBr(dia!)),
          ),
        ),
      );
}

class Vazio extends StatelessWidget {
  const Vazio(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(texto, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );
}

/// Diálogo de confirmação. Devolve `true` se a usuária confirmou.
Future<bool> confirmar(BuildContext context, {required String titulo, required String texto, required String acao}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(acao, style: const TextStyle(color: Cores.alerta))),
        ],
      ),
    ) ??
    false;

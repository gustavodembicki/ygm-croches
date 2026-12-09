import 'package:flutter/services.dart';

/// Versão instalada do app (do Android).
class VersaoInstalada {
  const VersaoInstalada(this.versionCode, this.versionName);
  final int versionCode;
  final String versionName;
}

/// Informações de um APK baixado, lidas pelo Android.
class InfoApk {
  const InfoApk(this.pacote, this.versionCode);
  final String pacote;
  final int versionCode;
}

/// Ponte com o lado Android (MainActivity.kt): versão instalada, conferência e instalação do APK.
class Plataforma {
  const Plataforma();

  static const _canal = MethodChannel('br.com.ygmcroches/plataforma');
  static const pacote = 'br.com.ygmcroches';

  Future<VersaoInstalada> versao() async {
    final m = await _canal.invokeMapMethod<String, Object?>('versao');
    return VersaoInstalada((m!['versionCode'] as num).toInt(), m['versionName'] as String? ?? '');
  }

  /// `null` se o arquivo não for um APK válido.
  Future<InfoApk?> conferirApk(String caminho) async {
    final m = await _canal.invokeMapMethod<String, Object?>('conferirApk', {'caminho': caminho});
    if (m == null) return null;
    return InfoApk(m['pacote'] as String? ?? '', (m['versionCode'] as num).toInt());
  }

  /// O Android exige que a usuária libere "instalar apps desconhecidos" para o YGM Croches uma vez.
  Future<bool> podeInstalar() async => await _canal.invokeMethod<bool>('podeInstalar') ?? false;

  Future<void> abrirPermissaoInstalar() => _canal.invokeMethod('abrirPermissaoInstalar');

  /// Abre a tela do Android "Deseja atualizar este app?".
  Future<void> instalar(String caminho) => _canal.invokeMethod('instalar', {'caminho': caminho});

  /// Dias de lembrete salvos pela versão Kotlin do app, ou -1.
  Future<int> diasLembreteAntigo() async => await _canal.invokeMethod<int>('diasLembreteAntigo') ?? -1;
}

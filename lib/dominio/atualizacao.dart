import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Erro com mensagem para mostrar à usuária.
class ErroAtualizacao implements Exception {
  const ErroAtualizacao(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// O arquivo baixado não pode ser instalado por cima deste app.
class ApkRecusado extends ErroAtualizacao {
  const ApkRecusado(super.mensagem);
}

/// Uma versão do app publicada nas Releases do repositório público (conteúdo do `latest.json`).
class VersaoPublicada {
  const VersaoPublicada({
    required this.versionCode,
    required this.versionName,
    required this.url,
    required this.sha256,
    required this.notas,
  });

  final int versionCode;
  final String versionName;
  final String url;
  final String sha256;
  final String notas;

  @override
  bool operator ==(Object other) =>
      other is VersaoPublicada &&
      other.versionCode == versionCode &&
      other.versionName == versionName &&
      other.url == url &&
      other.sha256 == sha256 &&
      other.notas == notas;

  @override
  int get hashCode => Object.hash(versionCode, versionName, url, sha256, notas);
}

abstract final class Atualizacao {
  /// Endereço fixo do manifesto da última versão publicada no [repo] (`dono/nome`).
  static String urlManifesto(String repo) => 'https://github.com/$repo/releases/latest/download/latest.json';

  static final _hex64 = RegExp(r'^[0-9a-f]{64}$');

  /// Lê o `latest.json`. Recusa manifestos incompletos e qualquer APK que não venha das Releases do
  /// próprio [repo] por HTTPS, para o app nunca baixar arquivo de outro lugar.
  static VersaoPublicada ler(String json, String repo) {
    final Object? o;
    try {
      o = jsonDecode(json);
    } on FormatException {
      throw const ErroAtualizacao('Manifesto de versão inválido.');
    }
    if (o is! Map<String, dynamic>) throw const ErroAtualizacao('Manifesto de versão inválido.');
    final Map<String, dynamic> m = o;
    String texto(String k) => m[k] == null ? '' : '${m[k]}'.trim();
    final code = switch (m['versionCode']) {
      final int i => i,
      final num n => n.toInt(),
      final String s => int.tryParse(s.trim()) ?? 0,
      _ => 0,
    };
    final v = VersaoPublicada(
      versionCode: code,
      versionName: texto('versionName'),
      url: texto('url'),
      sha256: texto('sha256').toLowerCase(),
      notas: texto('notas'),
    );
    if (v.versionCode <= 0) throw const ErroAtualizacao('Manifesto sem versionCode.');
    if (v.versionName.isEmpty) throw const ErroAtualizacao('Manifesto sem versionName.');
    if (!v.url.startsWith('https://github.com/$repo/releases/download/') || !v.url.endsWith('.apk')) {
      throw const ErroAtualizacao('Endereço do APK não confiável.');
    }
    if (!_hex64.hasMatch(v.sha256)) throw const ErroAtualizacao('Manifesto sem SHA-256 válido.');
    return v;
  }

  static bool temNovidade(int versionCodeInstalado, VersaoPublicada publicada) =>
      publicada.versionCode > versionCodeInstalado;

  static Future<String> sha256DoFluxo(Stream<List<int>> entrada) async => (await sha256.bind(entrada).first).toString();

  static String sha256DosBytes(List<int> bytes) => sha256.convert(bytes).toString();
}

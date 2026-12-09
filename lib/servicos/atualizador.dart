import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../dominio/atualizacao.dart';
import 'plataforma.dart';

/// Resposta de um download: o conteúdo e o tamanho em bytes (-1 se o servidor não informar).
class Download {
  const Download(this.conteudo, this.tamanho);
  final Stream<List<int>> conteudo;
  final int tamanho;
}

typedef AbrirUrl = Future<Download> Function(String url);
typedef ConferirApk = Future<void> Function(File apk, VersaoPublicada v);

/// Repositório público onde o CI publica os APKs (Releases + latest.json): o próprio repositório do app.
/// No CI: `--dart-define=YGM_REPO_VERSOES=$GITHUB_REPOSITORY`.
const repoVersoes = String.fromEnvironment('YGM_REPO_VERSOES', defaultValue: 'gustavodembicki/ygm-croches');

/// Verifica, baixa e confere novas versões publicadas nas Releases do repositório público [repo].
/// O Android sempre pede a confirmação da usuária antes de instalar, e só aceita o APK se ele
/// tiver a mesma assinatura do app instalado (chave YGM): os dados são mantidos.
class Atualizador {
  Atualizador({
    required this.pastaCache,
    this.repo = repoVersoes,
    this.plataforma = const Plataforma(),
    AbrirUrl? abrir,
    ConferirApk? conferirApk,
  })  : _abrir = abrir ?? abrirHttps,
        _conferirApk = conferirApk; // ignore: prefer_initializing_formals

  final String repo;
  final Plataforma plataforma;
  final Future<Directory> Function() pastaCache;
  final AbrirUrl _abrir;
  final ConferirApk? _conferirApk;

  Future<Directory> get _pasta async => Directory('${(await pastaCache()).path}/atualizacao');

  /// Devolve a versão publicada se ela for mais nova que a instalada; `null` se o app está em dia.
  Future<VersaoPublicada?> verificar(int versionCodeInstalado) async {
    final d = await _abrir(Atualizacao.urlManifesto(repo));
    final bytes = <int>[];
    await for (final parte in d.conteudo) {
      bytes.addAll(parte);
    }
    final v = Atualizacao.ler(utf8.decode(bytes, allowMalformed: true), repo);
    return Atualizacao.temNovidade(versionCodeInstalado, v) ? v : null;
  }

  /// Baixa o APK para o cache e confere o SHA-256 e o pacote antes de devolver o arquivo.
  Future<File> baixar(VersaoPublicada v, {void Function(double)? progresso}) async {
    final pasta = await _pasta;
    if (await pasta.exists()) await pasta.delete(recursive: true);
    await pasta.create(recursive: true);
    final apk = File('${pasta.path}/ygm-croches-${v.versionCode}.apk');
    final d = await _abrir(v.url);
    final saida = apk.openWrite();
    var total = 0;
    try {
      await for (final parte in d.conteudo) {
        saida.add(parte);
        total += parte.length;
        if (d.tamanho > 0 && progresso != null) progresso((total / d.tamanho).clamp(0.0, 1.0));
      }
    } finally {
      await saida.close();
    }
    try {
      if (await Atualizacao.sha256DoFluxo(apk.openRead()) != v.sha256) {
        throw const ApkRecusado('O arquivo baixado está corrompido. Tente de novo.');
      }
      await (_conferirApk ?? _conferirPacote)(apk, v);
    } catch (_) {
      if (await apk.exists()) await apk.delete();
      rethrow;
    }
    return apk;
  }

  /// O APK precisa ser deste app e ter exatamente a versão anunciada no manifesto.
  Future<void> _conferirPacote(File apk, VersaoPublicada v) async {
    final info = await plataforma.conferirApk(apk.path);
    if (info == null) throw const ApkRecusado('O arquivo baixado não é um APK válido.');
    if (info.pacote != Plataforma.pacote) throw const ApkRecusado('O APK baixado não é do YGM Croches.');
    if (info.versionCode != v.versionCode) throw const ApkRecusado('A versão do APK não confere com a anunciada.');
  }

  static Future<Download> abrirHttps(String endereco) async {
    final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      // github.com redireciona para o servidor de arquivos (também HTTPS); o HttpClient segue sozinho.
      final req = await cliente.getUrl(Uri.parse(endereco)).timeout(const Duration(seconds: 15));
      req.headers.set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final resp = await req.close().timeout(const Duration(seconds: 30));
      if (resp.statusCode == HttpStatus.notFound) throw const ErroAtualizacao('Nenhuma versão publicada ainda.');
      if (resp.statusCode != HttpStatus.ok) throw ErroAtualizacao('Servidor respondeu ${resp.statusCode}.');
      final conteudo = resp.timeout(const Duration(seconds: 30)).transform(
            StreamTransformer<List<int>, List<int>>.fromHandlers(handleDone: (sink) {
              cliente.close();
              sink.close();
            }),
          );
      return Download(conteudo, resp.contentLength);
    } catch (_) {
      cliente.close(force: true);
      rethrow;
    }
  }
}

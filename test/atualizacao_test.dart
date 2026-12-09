import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ygm_croches/dominio/atualizacao.dart';
import 'package:ygm_croches/servicos/atualizador.dart';

// Critérios 9 a 11 (contrato atualizacao-apk): verificação, validação do manifesto e integridade do download.
void main() {
  const repo = 'ygm/versoes';
  final apk = 'conteudo do apk'.codeUnits;
  final hashApk = Atualizacao.sha256DosBytes(apk);
  const urlApk = 'https://github.com/$repo/releases/download/v0.3.57/ygm-croches-0.3.57.apk';
  late Directory cache;

  setUp(() async => cache = await Directory.systemTemp.createTemp('ygm-cache-'));

  String manifesto({int code = 10, String url = urlApk, String? sha}) =>
      '{"versionCode":$code,"versionName":"0.3.0","url":"$url","sha256":"${sha ?? hashApk}","notas":"Novidades ♡"}';

  Atualizador atualizador(String json, {List<int>? conteudoApk, List<File>? conferidos}) => Atualizador(
        pastaCache: () async => cache,
        repo: repo,
        abrir: (url) async {
          if (url == Atualizacao.urlManifesto(repo)) return Download(Stream.value(json.codeUnits), -1);
          final b = conteudoApk ?? apk;
          if (url == urlApk) return Download(Stream.fromIterable([b.sublist(0, 5), b.sublist(5)]), b.length);
          throw ErroAtualizacao('URL inesperada: $url');
        },
        conferirApk: (f, _) async => conferidos?.add(f),
      );

  test('SHA-256 de valor conhecido', () {
    expect(Atualizacao.sha256DosBytes('abc'.codeUnits), 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
  });

  test('lê manifesto válido', () {
    expect(
      Atualizacao.ler(manifesto(sha: hashApk.toUpperCase()), repo),
      VersaoPublicada(versionCode: 10, versionName: '0.3.0', url: urlApk, sha256: hashApk, notas: 'Novidades ♡'),
    );
  });

  test('recusa manifesto inválido', () {
    for (final json in [
      'não é json',
      '[1, 2]',
      manifesto(code: 0),
      manifesto(url: 'http://github.com/$repo/releases/download/v0.3.0/a.apk'), // sem HTTPS
      manifesto(url: 'https://github.com/outro/repo/releases/download/v0.3.0/a.apk'), // outro repositório
      manifesto(url: 'https://exemplo.com/a.apk'),
      manifesto(sha: '123'),
    ]) {
      expect(() => Atualizacao.ler(json, repo), throwsA(isA<ErroAtualizacao>()), reason: json);
    }
  });

  test('só avisa quando a versão publicada é maior', () async {
    expect((await atualizador(manifesto()).verificar(9))!.versionCode, 10);
    expect(await atualizador(manifesto()).verificar(10), isNull);
    expect(await atualizador(manifesto()).verificar(11), isNull);
  });

  test('baixa e confere hash e pacote', () async {
    final conferidos = <File>[];
    final progresso = <double>[];
    final a = atualizador(manifesto(), conferidos: conferidos);
    final arquivo = await a.baixar((await a.verificar(1))!, progresso: progresso.add);
    expect(await arquivo.readAsBytes(), apk);
    expect(conferidos.map((f) => f.path), [arquivo.path]);
    expect(progresso.last, 1.0);
  });

  test('recusa APK corrompido e apaga o arquivo', () async {
    final conferidos = <File>[];
    final a = atualizador(manifesto(), conteudoApk: 'adulterado'.codeUnits, conferidos: conferidos);
    final v = (await a.verificar(1))!;
    await expectLater(a.baixar(v), throwsA(isA<ApkRecusado>()));
    expect(conferidos, isEmpty);
    expect(Directory('${cache.path}/atualizacao').listSync(), isEmpty);
  });
}

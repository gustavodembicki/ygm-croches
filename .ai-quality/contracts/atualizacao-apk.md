# Contrato: Atualização do APK pelo próprio app

- **Status:** aprovado em 2026-12-08 (pedido do dono: "seguir com a implementação com repositório público para verificar atualizações")
- **Risco:** alto (instala código no celular): download só de origem fixa, por HTTPS, com hash e conferência de pacote.

## Decisões

> **Emenda de 2026-12-09** ("deixar o app público, para as releases morarem nele somente"; "clonar o estado final dele para outro"; "não tenho mais acesso à chave"): o código foi para um repositório **público** novo, criado só com o estado final (sem o histórico antigo), que recebe as próprias Releases; o `ygm-croches-autoupdate` e o token `YGM_VERSOES_TOKEN` deixam de ser usados. A chave de assinatura foi **trocada** (a anterior ficou no histórico do repositório antigo e foi aposentada) e vive só nos segredos `YGM_KEYSTORE_BASE64` + `YGM_KEYSTORE_PASSWORD`. A publicação roda num job separado, o único com `contents: write`, usando o `GITHUB_TOKEN`. Instalações antigas migram por backup → desinstalar → instalar → restaurar (decisão do dono: só ele tem o app instalado). Os itens 1 e 2 abaixo valem com essa troca.

1. O código continua em `ygm-croches` (privado, guarda a keystore criptografada). Os APKs são publicados em um repositório **público** só de versões (`gustavodembicki/ygm-croches-autoupdate`, configurável por `YGM_REPO_VERSOES`).
2. Publicação a **todo push na `main`** (emenda de 2026-12-08: "todo deploy gera um release") no GitHub Actions: Release `v<ygmVersaoBase>.<run_number>` com `ygm-croches-<versão>.apk` e `latest.json`. Token `YGM_VERSOES_TOKEN` (fine-grained, Contents: write só no repositório de versões).
3. O app consulta `https://github.com/<repo>/releases/latest/download/latest.json` ao abrir (no máximo a cada 12 h, silencioso) e por botão em ⚙. A instalação usa `PackageInstaller` (em `android/.../MainActivity.kt`, chamado do Dart por canal); o Android sempre pede confirmação.
4. `versionCode = 100 + run_number` no CI (crescente); `versionName = <ygmVersaoBase>.<run_number>` (base em `gradle.properties`). Notas = mensagem do commit (título do PR nos merges).

## Critérios de aceite

| # | Critério | Prova |
|---|---|---|
| 9 | Só avisa quando o `versionCode` publicado é maior que o instalado | `test/atualizacao_test.dart` |
| 10 | Recusa manifesto inválido: sem versão, APK fora das Releases do repositório configurado, sem HTTPS, SHA-256 inválido | `test/atualizacao_test.dart` |
| 11 | APK baixado com hash diferente do manifesto é recusado e apagado; arquivo que não é APK é recusado na conferência de pacote | `test/atualizacao_test.dart` |
| 12 | CI não publica APK com chave de debug; `latest.json` gerado com hash do APK publicado | Workflow + simulação local do passo |
| 13 | Atualização real no celular mantém pedidos e clientes | Teste manual no celular (pendente) |

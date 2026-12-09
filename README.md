# YGM Croches

App Android (Flutter) para a gestão do ateliê **YGM Croches – Moda Artesanal com Alma ♡**: pedidos, orçamentos, clientes, materiais e financeiro, tudo offline num banco SQLite no próprio celular.

| Início | Pedidos | Pedido | Resumo do pedido |
|---|---|---|---|
| ![Início](docs/capturas/1-painel.png) | ![Pedidos](docs/capturas/2-pedidos.png) | ![Pedido](docs/capturas/3-pedido.png) | ![Resumo](docs/capturas/4-pedido-resumo.png) |

## O que o app faz

- **Pedidos e orçamentos**: cada peça passa por *Orçamento → Aprovado → Em produção → Pronto → Entregue* (ou *Cancelado*), com data de entrega, materiais, pagamentos e observações.
- **Preço**: material (pago pela cliente) + mão de obra = preço final. O **ganho** é a mão de obra; o app mostra quanto já foi pago e quanto falta receber.
- **Início**: valor a receber, ganho do mês (pedidos entregues), orçamentos abertos, atrasados, entregas dos próximos 7 dias e **lista de compras** (materiais ainda não comprados de pedidos aprovados).
- **Materiais**: catálogo com preço de referência e sobras guardadas. O preço é copiado para o pedido: mudar o catálogo não altera pedidos antigos.
- **WhatsApp**: envia o orçamento pronto ou avisa que a peça ficou pronta, abrindo a conversa com a cliente.
- **Lembretes**: notificação diária (por volta das 8h) de pedidos atrasados ou com entrega em até N dias (padrão 2; ajuste em ⚙).
- **Atualizações**: ao abrir (no máximo a cada 12 h) e em ⚙ → *Verificar atualização*, o app confere se há versão nova, mostra o que mudou, baixa o APK, confere a integridade e abre a tela de atualização do Android. Os dados são mantidos.
- **Backup**: ⚙ → *Exportar backup* gera um arquivo `.db` para guardar no Drive ou no WhatsApp; *Restaurar backup* volta esse arquivo (arquivos inválidos são recusados sem mexer nos dados).

## Instalar no celular

1. Baixe o APK da última versão em **[Releases](https://github.com/gustavodembicki/ygm-croches/releases/latest)** (depois disso, o próprio app avisa das novas versões).
2. Abra o arquivo `.apk` no celular e permita "instalar apps desconhecidos" quando o Android pedir.
3. Na primeira abertura, permita as notificações.

### Assinatura do APK (atualizações sem perder dados)

O Android só atualiza o app se o novo APK tiver a **mesma assinatura** do instalado. Todo APK de produção é assinado com a chave própria `ygm-release.p12` (certificado `CN=YGM Croches`, alias `ygm`). Para ver a impressão digital: `keytool -list -v -keystore ygm-release.p12 -storetype PKCS12`.

**Chave nova desde dezembro de 2026.** A chave anterior foi aposentada; APKs assinados com ela (versões até 0.3.x do repositório antigo) não atualizam por cima. Para migrar: ⚙ → *Exportar backup* → desinstalar o app → instalar a versão nova → ⚙ → *Restaurar backup*. Depois disso, as próximas versões instalam por cima.

Criar a chave (uma vez, no seu computador; `keytool` vem com qualquer JDK 17+ ou com o Android Studio):

```bash
keytool -genkeypair -keystore ygm-release.p12 -storetype PKCS12 -alias ygm \
  -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=YGM Croches"
```

Use uma senha longa e aleatória (o CI usa a mesma senha para o arquivo e para a chave).

- **A chave não fica neste repositório** (nem no histórico). Ela existe só no seu gerenciador de senhas e em dois segredos do GitHub Actions (GitHub → Settings → Secrets and variables → Actions):
  - `YGM_KEYSTORE_BASE64`: o arquivo `.p12` em base64 (`base64 -w0 ygm-release.p12`, no macOS `base64 -i ygm-release.p12`);
  - `YGM_KEYSTORE_PASSWORD`: a senha da chave.
- O CI grava a chave só na pasta temporária do runner, assina e apaga. PRs vindos de forks não recebem segredos e geram APK com chave de debug.
- Sem os segredos, o CI gera um APK com chave de debug e avisa ("não instale este APK"). O passo *Conferir assinatura* falha se os segredos existirem e o APK não sair com a chave YGM.
- **Nunca perca a senha nem o arquivo da chave**: sem eles não dá para publicar atualizações por cima do app instalado.
- `.gitignore` recusa `*.p12`, `*.jks`, `*.keystore` e a pasta `keystore/`: não commite a chave.

### Publicar uma versão nova (atualização pelo app)

O código e as versões ficam neste repositório **público**: o app baixa as atualizações das Releases daqui, sem senha.

**Todo push na `main` (por exemplo, o merge de um PR) publica uma versão.** O workflow testa, gera o APK assinado com a chave YGM e, num job separado (o único com permissão de escrita, pelo `GITHUB_TOKEN` do próprio workflow), cria uma Release `v0.3.<execução>` com:

- o APK `ygm-croches-0.3.<execução>.apk`;
- o `latest.json` (`versionCode`, `versionName`, `url`, `sha256`, `notas`), que o app consulta.

Ele recusa publicar APK com chave de debug. As notas que aparecem no aviso do app são a mensagem do commit (num merge de PR, o título do PR). O `versionCode` é `100 + número da execução`, sempre crescente. Para mudar a versão base (`0.3` → `1.0`), edite `ygmVersaoBase` em `android/gradle.properties`. Pushes em outras branches e PRs só geram o APK de teste nos Artifacts.

Configuração recomendada no GitHub (uma vez):

- **Settings → Branches**: proteja a `main` (exigir PR e CI verde), já que todo push nela vira uma Release pública.
- **Settings → Actions → General**: em *Fork pull request workflows*, exija aprovação para todos os colaboradores externos.

O app só aceita APK vindo das Releases do repositório com que foi gerado (`--dart-define=YGM_REPO_VERSOES`, no CI o próprio repositório), por HTTPS, com o SHA-256 do `latest.json`, com o pacote `br.com.ygmcroches` e com a versão anunciada. O Android ainda exige a mesma assinatura e a confirmação da usuária. Na primeira atualização ele pede para permitir "instalar apps desconhecidos" para o YGM Croches.

> Mudou o banco de dados? Suba `Banco.versao` em `lib/dados/banco.dart`, escreva a migração (`onUpgrade`) e um teste de migração **antes** de publicar: a atualização mantém o banco existente.

## Desenvolvimento

**Flutter** (Dart) com Material 3, `sqflite` (SQLite), `workmanager` + `flutter_local_notifications` (lembretes), `url_launcher` (WhatsApp) e `file_picker` (backup). Requer Flutter 3.50+ e Android SDK; o CI usa Flutter 3.50.2 e Java 17.

```bash
flutter pub get
flutter test                 # testes (regras, banco, backup, atualização, telas)
flutter run                  # roda num celular/emulador conectado
YGM_KEYSTORE=/caminho/ygm-release.p12 YGM_KEYSTORE_PASSWORD=... flutter build apk --release   # APK assinado com a chave YGM
```

Estrutura:

- `lib/dominio/`: regras puras (dinheiro em centavos, resumo financeiro, painel, lembretes, WhatsApp, manifesto de atualização).
- `lib/dados/`: banco SQLite e repositório. O esquema é **idêntico** ao do antigo app Kotlin (Room), no mesmo arquivo `ygm-croches.db`.
- `lib/servicos/`: backup, lembretes em segundo plano, preferências e atualizador.
- `lib/ui/`: telas.
- `android/`: projeto Android do Flutter. `MainActivity.kt` só faz o que o Flutter não faz sozinho: ler a versão instalada, conferir o APK baixado e abrir o instalador do Android (`PackageInstaller`).

### Migração Kotlin → Flutter (dezembro de 2026)

O app foi reescrito em Flutter mantendo o **mesmo pacote** (`br.com.ygmcroches`), a **mesma chave da época** e o **mesmo banco**: a versão Flutter instalou por cima da Kotlin pela atualização do próprio app, sem perder pedidos, clientes nem a configuração de lembretes. Backups `.db` feitos na versão Kotlin podem ser restaurados na Flutter (e vice-versa).

As capturas em `docs/capturas/` são da versão Kotlin; o visual da versão Flutter segue a mesma paleta e o mesmo layout.

O contrato de escopo e critérios de aceite está em [`.ai-quality/contracts/app-mvp.md`](.ai-quality/contracts/app-mvp.md).

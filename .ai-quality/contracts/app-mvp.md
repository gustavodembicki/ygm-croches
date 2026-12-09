# Contrato: App YGM Croches (MVP Android)

- **Status:** aprovado em 2026-12-07 (com emendas a partir das respostas da usuária)
- **Ciclo atual:** 1 de 3

## Objetivo

Tirar do papel a gestão do ateliê de crochê artesanal: um app Android, offline (SQLite local), para pedidos, orçamentos, materiais, clientes e financeiro, mostrando quanto custou, quanto foi cobrado, quanto ela ganhou e o que está para entregar.

## Decisões aprovadas

1. Stack: ~~Kotlin + Jetpack Compose + Room (SQLite)~~ → **Flutter (Dart) + sqflite (SQLite)** desde 2026-12-08, a pedido do dono ("mudar para Flutter"). Mesmo pacote, chave e banco da versão Kotlin (atualiza por cima sem perder dados). Somente Android, sem iPhone, sem site.
2. Backup: botão "Exportar backup" (arquivo .db pelo seletor do Android: Drive, WhatsApp, e-mail) e "Restaurar backup".
3. Preço: ela estima a **mão de obra**; o **material é pago pela cliente**. Preço final = material + mão de obra. Ganho = mão de obra.
4. Estoque: trabalho é sob demanda. Material comprado por pedido; o catálogo de materiais serve de referência de preço e registro opcional de sobras. Há **lista de compras** dos pedidos aprovados.
5. Distribuição: APK (sem Play Store).
6. Já no MVP: **notificação** de entrega próxima/atrasada e **integração com WhatsApp** (abrir conversa com mensagem pronta).

## Escopo / fora do escopo

- Dentro: clientes, catálogo de materiais, pedidos/orçamentos com status, materiais por pedido, pagamentos, painel, lista de compras, lembretes, WhatsApp, backup, tema da marca.
- Fora: site, iOS, sincronização em nuvem, multiusuário, Play Store, nota fiscal, loja online.

## Critérios de aceite

| # | Critério | Prova |
|---|---|---|
| 1 | Pedido com materiais R$ 30,00 + R$ 12,50 e mão de obra R$ 180,00 mostra total R$ 222,50 e ganho R$ 180,00; após sinal de R$ 100,00, a receber R$ 122,50 | Teste unitário |
| 2 | Lista de compras mostra só materiais não comprados de pedidos aprovados/em produção | Teste do banco (`test/repositorio_test.dart`, SQLite real via FFI) |
| 3 | Alterar o custo de um material do catálogo não altera os valores de pedidos já registrados | Teste do banco |
| 4 | Painel classifica atrasados e entregas dos próximos 7 dias corretamente, inclusive na virada de mês | Teste com datas fixas |
| 5 | Backup exportado e restaurado devolve os mesmos dados; arquivo inválido é recusado sem apagar os dados atuais | Teste com banco em arquivo + teste manual no celular |
| 6 | Lembrete notifica pedidos ativos com entrega em até N dias (padrão 2) ou atrasados; ignora orçamentos, entregues e cancelados | Teste unitário da seleção (`test/dominio_test.dart`); notificação real no celular |
| 7 | WhatsApp: telefone brasileiro normalizado (55 + DDD + número) e link `wa.me` com o texto do orçamento codificado | Teste unitário |
| 8 | APK compila (`flutter build apk`) no GitHub Actions; telas abrem com dados reais | Build no CI + `test/widgets_test.dart` + instalação no celular dela |

## Risco

Standard. Depois que houver dados reais, mudança de esquema do banco passa a ser **alto risco** e exige teste de migração.

## Efeitos externos autorizados

Commit e push na branch `ccr-0e823204-gjrx7h` do repositório `ygm-croches` e PR em rascunho.

## Premissas

- Uma única usuária, um celular, Android 8.0+ (minSdk 26).
- Valores em centavos (inteiros); datas como dia (sem hora); moeda BRL; idioma pt-BR.

## Estado (2026-12-07)

- Ciclo 1 de 3 concluído. 19 testes passando localmente (`./gradlew testDebugUnitTest`), `assembleDebug` e `assembleRelease` OK.
- Teste de mutação: 9 testes falharam com as regras quebradas de propósito (ganho, lista de compras, painel, lembretes, WhatsApp, validação do backup) e voltaram a passar após restaurar.
- Pendente (só no celular): instalação do APK, notificação real, abertura do WhatsApp, exportar/restaurar backup pelo seletor de arquivos.
- Decisão pendente: chave própria de assinatura do APK (hoje usa a chave de debug; trocar de máquina de build exige desinstalar → usar backup).

## Emenda 2026-12-08: migração para Flutter

- Pedido do dono: trocar Kotlin por Flutter.
- Compatibilidade obrigatória: `applicationId` `br.com.ygmcroches`, chave `ygm-release.p12` (só nos segredos do CI; chave nova desde 2026-12-09, a anterior foi aposentada e exige backup → reinstalar → restaurar), banco `ygm-croches.db` com o mesmo esquema e versão 1 do Room, mesmo formato de backup, mesmo fluxo de atualização (`latest.json`).
- Risco: **alto** (primeira atualização troca o app inteiro sobre dados reais). Antes de publicar na `main`: fazer backup no celular, instalar o APK de teste por cima e conferir pedidos, clientes e lembretes.
- Pendente (só no celular): atualização Kotlin → Flutter mantendo os dados, notificação diária, WhatsApp, exportar/restaurar backup.

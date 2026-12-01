---
paths:
  - "src/modules/credits/**"
  - "src/modules/billing/**"
---

# Créditos e billing

## Fonte única de custos

`src/modules/credits/credit-costs.ts` é o **único** lugar com custos (`CREDIT_COSTS`) e capabilities por ação (`ACTION_CAPABILITY`). `CreditAction` é derivado das chaves de `CREDIT_COSTS`. Nunca escreva o número de um custo no código; use `CREDIT_COSTS.X`.

| Ação | Custo | Capability | Onde é cobrada |
|---|---|---|---|
| `CHAT_ASK_ONE` | 1 | chat | `CreditsGuard` em `POST /ask-to-one` |
| `CHAT_ASK_ALL` | 4 | chat | `CreditsGuard` em `POST /ask-to-all` |
| `GAME_ACTION` | 1 | games | `CreditsGuard` em `POST /ai/game-action` e `POST /hangman/:idSession` |
| `TTS_RESPONSE` | 5 | audio | manualmente em `AppService.askGameAction` (RPG: mestre e jogador IA com voz) |
| `MUSIC_GEN` | 15 | music | manualmente em `AppService.askGameAction` (rap-battle) |
| `RPG_TURN`, `RAP_VERSE_TEXT` | 3, 2 | games | **não são cobradas**: existem na tabela, mas nada as usa |

## Cobrança

- `CreditsService.charge(userId, { amount, action, reason, idempotencyKey? })` é atômica: um `findOneAndUpdate` com filtro `balance >= amount`. Saldo insuficiente lança 402 com corpo `{ statusCode, code: 'INSUFFICIENT_CREDITS', message, balance, required }`.
- O `CreditsGuard` checa a capability antes de cobrar. Se o plano não tem a capability, lança 403 `{ statusCode, code: 'FEATURE_NOT_ALLOWED', message, capability, planSlug }`.
- **Cobrança manual** (em fluxo composto, dentro de service) **não passa pelo guard**, então precisa checar a capability (`ACTION_CAPABILITY[acao]`) por conta própria.
  - Bug atual: as cobranças de `TTS_RESPONSE` e `MUSIC_GEN` não fazem essa checagem. Usuários free e basic são cobrados por áudio e música mesmo sem `audio`/`music` no plano.
- Em cobrança manual, guarde o `transactionId` e chame `refund(transactionId, motivo)` no `catch` de **toda** etapa que pode falhar depois da cobrança.
- Idempotência: o guard lê o header `Idempotency-Key`, e `charge()` checa a chave na aplicação (o índice único legado é removido no `onApplicationBootstrap`). Use a chave quando o mesmo pedido puder ser reenviado.
- As transações são append-only: nunca edite nem apague. `refund` só age sobre transações do tipo `debit` e não faz nada nas demais.

## Papéis isentos

- `ROLES_EXEMPT_FROM_CHARGE = ['admin', 'beta_tester']`.
- O guard pula a checagem de capability para esses papéis.
- `charge()` registra uma transação `role_exempt` com amount 0.
- Não duplique o check de papel em controllers ou services.

## Planos e carteira

- O seed fica em `seeders/plans.seed.ts`:
  - `free`: 50 créditos, capability `chat`;
  - `basic`: 600 créditos, `chat` e `games`;
  - `premium`: 2500 créditos, as quatro capabilities, com `unlimitedSoftCap` de 2500.
- `BillingService.onModuleInit` faz o upsert idempotente dos planos e migra o slug legado `pro` para `basic`. Não use `pro` em código novo.
- `ensureFreeSubscription(userId)` já é chamado por `getActiveSubscription`.
- O premium aparece como `isUnlimited: true`, mas **continua sendo debitado** e pode receber 402.
- O reset mensal é lazy, feito em `ensureWallet`. `runScheduledResets` existe, mas nada o chama (não há scheduler).
- `GET /auth/me` devolve `plan` (`slug`, `capabilities`, `monthlyCredits`, `unlimitedSoftCap`) e `credits` (`balance`, `monthlyAllowance`, `isUnlimited`, `periodEnd`). Campo novo aqui precisa ser espelhado em `CurrentUser`/`UserPlan`/`UserCredits` no front.

## Header de saldo (`CreditsBalanceInterceptor`)

- É global. A intenção é enviar `X-Credits-Balance` (número ou `unlimited`) e `X-Credits-Plan` depois de cada request autenticado.
- Bugs atuais:
  - O `tap(async ...)` não é aguardado, e as rotas com `@Res()` já responderam quando ele roda. Na prática o header quase nunca sai.
  - O CORS em `main.ts` não tem `exposedHeaders`, então o browser não conseguiria lê-lo de qualquer forma.
- Para corrigir: calcule o saldo antes de responder (por exemplo com `mergeMap`/`from`) **e** adicione `exposedHeaders: ['X-Credits-Balance', 'X-Credits-Plan']` no `enableCors`.
- Efeito colateral: o interceptor cria carteira e assinatura no primeiro request autenticado do usuário.

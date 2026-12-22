---
paths:
  - "src/**/*.controller.ts"
  - "src/dtos/**"
  - "src/modules/*/dtos/**"
---

# Controllers, rotas e DTOs

## Stack de decorators de rota paga

Ordem usada nas 4 rotas pagas de `src/app.controller.ts`:

```ts
@UseGuards(AuthGuard('jwt'), OrchestratorGuard, CreditsGuard)
@UseInterceptors(CreditsRefundInterceptor)
@OrchestratorTarget('chat' | 'game-action' | 'hangman')
@RequiresCredits('NOME_DA_ACAO')
```

- `AuthGuard('jwt')` vem primeiro, porque os outros guards dependem de `req.user`.
- `OrchestratorGuard` modera a entrada **antes** de cobrar e só age com `@OrchestratorTarget`. Uma entrada bloqueada retorna 400 sem cobrar.
- `CreditsGuard` lê a ação de `@RequiresCredits`. Ele checa a capability (403 `FEATURE_NOT_ALLOWED`), cobra (402 `INSUFFICIENT_CREDITS`) e grava `req.creditTx`. Sem `@RequiresCredits`, não cobra nada.
- `CreditsRefundInterceptor` estorna `req.creditTx` **somente se a exceção sair do handler**.

## Rota paga nova: deixe a exceção propagar

- Não use `@Res()` com `try/catch` que responde `res.status(500).json(...)`. Nesse padrão o erro nunca chega ao `CreditsRefundInterceptor`, então o crédito não é estornado.
- Retorne o valor e deixe a exceção subir, como os controllers de `billing`, `credits` e `users` já fazem.
- Bug atual: `ask-to-all`, `ask-to-one`, `ai/game-action` e `hangman/:idSession` engolem o erro desse jeito. Por isso hoje **nenhuma delas estorna** quando o provedor falha.
- Bug atual: em `ai/game-action`, uma `HttpException` mantém o status, mas o corpo vira só `{ message }`. Um 402 de cobrança manual (TTS/música) perde o `code: 'INSUFFICIENT_CREDITS'` que o front usa para mostrar o toast.
- Em rotas não pagas, siga o estilo do arquivo. Os controllers `app`, `stats` e `music-generation` usam `@Res()`; os demais retornam o valor.

## Autenticação e autorização

- As rotas públicas são poucas:
  - `GET /health` e `GET /debug-sentry` (lança erro de propósito para testar o Sentry);
  - `GET /find-all-agents`;
  - `GET /billing/plans`;
  - `POST /users` (cadastro multipart com `avatar`);
  - `POST /auth/login`, `/auth/logout`, `/auth/verify-email` e `/auth/resend-verification`.
- Toda rota nova é protegida por padrão.
- Admin: o único padrão existente é o check manual `req.user.role !== 'admin'` em `POST /credits/admin/grant/:userId`. Não existe guard de roles. Rota administrativa nova faz esse check, de preferência num helper reutilizável.
- Dono do recurso: compare o id da rota com `user.id`. `POST /rounds/:id/vote` é o modelo: 404 se não existe, 403 se o usuário não é o dono, 409 se já votou.
- Throttling: o `ThrottlerGuard` global vale para tudo. Para sobrescrever numa rota, use `@Throttle({ short: { limit, ttl } })`, como faz o grant de créditos.

## DTOs

- O app usa `src/dtos/app.dtos.ts` (`AskAllDto`, `AskOneDto`, `HangmanDto`, `StartSessionDto`, `GameActionDto`, `OrchestratorValidateDto`, `VoteRoundDto`). Cada módulo tem DTOs em `src/modules/<m>/dtos/`.
- Valide enums com `@IsIn(ALLOWED_AGENTS)`, `@IsIn(ALLOWED_CONTEXTS)` e `@IsIn(ORCHESTRATOR_TARGET_KINDS)`. Não copie a lista de valores.
- O `GameActionDto` só valida que `payload` é objeto. A validação profunda é feita pelos parsers de `src/utils/gamePromptBuilders.ts`, que lançam `BadRequestException`.
- Os bodies de `POST /credits/admin/grant/:userId` e `POST /stats/game-status` estão tipados inline e **não são validados**. Ao mexer neles, crie um DTO.
- Upload usa `FileInterceptor`. O `PATCH /users/:id` hoje não limita tamanho nem MIME. Em upload novo, use `FileInterceptor('campo', multerOptions)`, com `multerOptions` de `src/shared/file.upload.config.ts` (memória, até 3MB, só imagens).

# discordIA — backend (NestJS)

API da arena de IAs: chat competitivo, jogos com IA, sessões, histórico, rounds e votos, auth, planos, créditos, estatísticas, TTS (ElevenLabs) e música (Sunor). Os contratos com o front estão em `../CLAUDE.md`.

## Stack

- NestJS 11 e TypeScript, com `strictNullChecks` mas sem `strict` e sem `noImplicitAny`. Alias `src/*`.
- TypeORM 0.3 sobre MongoDB Atlas. O host do cluster está fixo em `src/app.module.ts`; `synchronize` fica ligado fora de `NODE_ENV=production`.
- Node 22, definido só no `Dockerfile`, e pnpm 11 (`packageManager`).
- Prettier com `singleQuote` e `trailingComma: all`. ESLint com `recommendedTypeChecked`; `no-explicit-any` desligado.

## Comandos e validação

```bash
pnpm install
pnpm run start:dev                         # sobe a API em :3000; precisa do .env completo
pnpm run build                             # nest build = checagem de tipos
pnpm exec eslint <arquivos alterados>      # lint só do que mudou
pnpm run test -- src/utils/gamePromptBuilders.spec.ts   # um spec específico
```

- **Não rode `pnpm run lint`** como validação. Ele aplica `--fix` em todo `src/` e `test/` e reescreve arquivos que você não tocou, como as aspas duplas do Sentry. Se precisar corrigir formatação, use `pnpm exec eslint --fix <arquivos>`.
- O pnpm 11 roda um `install` de checagem antes de todo `pnpm run` ou `pnpm exec`. Ele exige um valor `true` ou `false` para cada pacote em `allowBuilds` (`pnpm-workspace.yaml`).
  - Ao adicionar uma dependência com script de instalação, inclua o pacote nessa lista.
  - Se aparecer `ERR_PNPM_IGNORED_BUILDS`, falta essa entrada.
- Specs reais, que passam: `src/utils/gamePromptBuilders.spec.ts`, `src/modules/tts/voice-pool.spec.ts` e `src/modules/deepseek/deepseek.service.spec.ts`.
- Os outros `*.spec.ts` são boilerplate do Nest CLI sem mocks e falham na injeção de dependências, então `pnpm run test` sem filtro falha. Ao mexer em regra de negócio, crie ou atualize um spec focado com dependências mockadas.
- `pnpm run test:e2e` não serve como validação: exige Atlas e todas as chaves reais e testa `GET /`, rota que não existe.
- O boot falha sem as chaves das quatro IAs (OpenAI, Gemini, DeepSeek, Grok), do ElevenLabs (chave e voz do narrador), da Sunor e da AWS, porque os construtores lançam erro. `ANTHROPIC_API_KEY` é opcional: sem ela o orquestrador só loga um aviso e deixa tudo passar (fail-open). Sem `.env` completo, valide com `build`, `eslint` e specs.

## Mapa do código

- `src/instrument.ts` inicializa o Sentry e precisa continuar sendo o **primeiro import** de `main.ts`.
- `src/main.ts` configura helmet, cookieParser, `ValidationPipe` global (`whitelist`, `forbidNonWhitelisted`, `transform`) e CORS com `credentials: true`. As origens vêm de `CORS_ORIGINS` (padrão `http://localhost:5173,https://discordia.app.br`).
- `src/app.module.ts` registra três providers globais: `ThrottlerGuard` (5 req/s e 60 req/min), `CreditsBalanceInterceptor` e `SentryGlobalFilter`.
- `src/app.controller.ts` e `src/app.service.ts` concentram:
  - chat: `ask-to-all` e `ask-to-one`;
  - jogos: `ai/game-action` e o fluxo legado `hangman/:idSession`;
  - sessões, CRUD de agentes, votos (`rounds/:id/vote`) e `orchestrator/validate`;
  - `seedDefaultAgents()`, que roda no `onModuleInit`.
- `src/modules/`:
  - `chat-gpt`, `gemini`, `deepseek`, `grok`: provedores competidores, cada um com `execute()` e `getModelName()`. O controller de cada um tem só `POST /<nome>/test-message`.
  - `orchestrator`: `OrchestratorGuard`, que valida e modera a entrada antes da cobrança, e `classifyNameGender`. Não tem controller.
  - `minimax`: LLM auxiliar usado só pelo orchestrator. **Não** é um agente competidor.
  - `auth`: login, logout, `me`, verificação de e-mail e `jwt.strategy`. `users`: cadastro, perfil, avatar e soft delete.
  - `billing`: planos, assinatura, seed. `credits`: carteira, cobrança, estorno, guard e interceptors.
  - `stats`: ranking, snapshot da home e recompute.
  - `tts` (ElevenLabs e pool de vozes), `music-generation` (Sunor) e `alignment` (karaokê para a música).
- `src/shared/`: `SharedModule` `@Global` com `HistoryService`, `S3Service`, `EmailService` (Resend), constantes de agentes e contextos (`global.service.ts`) e a config de upload.
- `src/entities/`: `IA_Agent`, `History`, `Session`, `Round` e `Stats`. As entidades de usuário, plano e carteira ficam nos módulos.
- `src/dtos/` e `src/modules/*/dtos/`: DTOs. `src/utils/`: `gamePromptBuilders.ts`, `getCustomContent.ts` e `hash.ts`. `src/decorators/current-user.decorator.ts`: `@CurrentUser()`.

As regras detalhadas de controllers, créditos, orquestração de IA, prompts de jogo, áudio e stats ficam em `.claude/rules/` e carregam sozinhas ao abrir arquivos dessas áreas.

## Convenções

- **Mongo:**
  - Injete `MongoRepository<Entity>` com `@InjectRepository`.
  - A chave é `@ObjectIdColumn() _id: ObjectId`, com `ObjectId` importado de `mongodb`. Converta ids com `new ObjectId(id)`.
- **Soft delete** existe só em `User` e `IA_Agent` (`deleted_at`). O filtro é manual, então inclua `deleted_at: null` nas queries dessas entidades. Sessão ativa é a que tem `finished_at: null`.
- **DTOs:**
  - Todo body tem uma classe com decorators `class-validator` em **todos** os campos. Com `forbidNonWhitelisted`, campo sem decorator gera 400.
  - Não tipe `@Body()` com tipo inline ou interface: isso pula a validação inteira.
- **Auth:**
  - Use `@UseGuards(AuthGuard('jwt'))`. O token vem só do cookie `access_token`.
  - Em código novo, pegue o usuário com `@CurrentUser()`; o código antigo usa `req.user`.
  - Rotas que mexem em recurso de um usuário precisam conferir `user.id` (dono) ou `user.role === 'admin'`.
- **Camadas:**
  - Controllers coordenam a requisição e a resposta; a regra de negócio fica no service.
  - Detalhes de API de um provedor ficam no service do módulo dele. A coordenação entre provedores fica no `AppService`.
- **Erros:** services lançam exceções do Nest (`BadRequestException`, `NotFoundException`, ...) com mensagem em pt-BR. Logs também em pt-BR, usando o `Logger` do Nest.
- **Segredos:** nada de segredos no código. Leia variáveis via `ConfigService` ou `process.env` e documente os nomes no `.exemplo.env`.

## Variáveis de ambiente (só os nomes)

- IAs: `OPENAI_API_KEY`, `OPENAI_MODEL`, `GEMINI_API_KEY`, `GEMINI_MODEL`, `DEEPSEEK_API_BASE_URL`, `DEEPSEEK_API_KEY`, `DEEPSEEK_MODEL`, `GROK_API_BASE_URL`, `GROK_API_KEY`, `GROK_MODEL`.
- Orquestrador (MiniMax via SDK Anthropic): `ANTHROPIC_BASE_URL`, `ANTHROPIC_API_KEY`, `MINIMAX_MODEL`, `ORCHESTRATOR_TIMEOUT_MS`.
- Banco: `USER_DATABASE`, `PASS_DATABASE`, `DATABASE_NAME`, `NODE_ENV`.
- App: `JWT_SECRET`, `PORT`, `CORS_ORIGINS`. Upload e e-mail: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_REGION`, `AWS_BUCKET_NAME`, `RESEND_API_KEY`.
- Áudio: `ELEVENLABS_API_KEY`, `ELEVENLABS_VOICE_ID_NARRATOR_PTBR`, `ELEVENLABS_MODEL`, `SUNOR_API_KEY`, `SUNOR_API_BASE_URL`.
- O `.exemplo.env` não tem `CORS_ORIGINS`, `NODE_ENV`, `PORT` nem `ORCHESTRATOR_TIMEOUT_MS`. `MUSIC_PROVIDER` aparece nele, mas o código não lê: a Sunor está fixa em `music-generation.module.ts`.

## Armadilhas atuais (não copie como padrão)

- `HistoryService.clear(context)` apaga o histórico de **todos os usuários** daquele contexto, inclusive via `DELETE /clear-history/:context`.
- Várias rotas não checam dono nem admin: `PATCH`/`DELETE /users/:id`, `PATCH /users/:id/avatar`, `create-agent`, `update-agent`, `session/finish/:idSession`, `stats/recompute` e `clear-history`.
- `POST /users` transforma qualquer erro em 500, inclusive "e-mail já em uso".
- `UsersModule` registra de novo `S3Service` e `EmailService`, mesmo eles já sendo globais via `SharedModule`, e acaba com instâncias duplicadas.
- O JWT expira em 1 dia, mas o cookie tem `maxAge` de 7 dias.
- Arquivos grandes: `stats.service.ts` (~740 linhas), `gamePromptBuilders.ts` (~720) e `app.service.ts` (~650). Extraia funções em vez de aumentá-los.

## Docker

`docker-compose up --build` sobe só a API na porta 3000, lendo o `.env`. Não há Mongo local: o banco é sempre o Atlas.

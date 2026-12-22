<p align="center">
  <img src="https://github.com/user-attachments/assets/b66e699f-70a2-43e4-b5da-015a9b5cc84a" width="250" alt="Nest Logo" />
</p>

<p align="center">Um chat conflituoso entre as principais IAs do mercado, disputando para dar a melhor resposta para suas perguntas.</p>

# discordIA

## Descrição

Prepare-se para uma experiência única de inteligência artificial!
discordIA é uma API NestJS que funciona como uma arena digital onde múltiplas IAs competem para entregar a melhor resposta possível.
Cada pergunta pode ser enviada para todos os agentes ou para um agente específico, mantendo histórico por usuário e contexto.

A API também gerencia jogos com IA, rounds e votos, estatísticas, planos, créditos, assinaturas, narração TTS para RPG e geração/polling de música para batalhas de rima.

Agentes suportados:

- ChatGPT
- Gemini
- Deepseek
- Grok

Contextos suportados:

- `chat`
- `chess`
- `hangman-chooser`
- `hangman-guesser`
- `jokenpo`
- `rpg`
- `rap-battle`

## Stack

- Node.js 22
- NestJS 11
- TypeScript
- MongoDB Atlas com TypeORM
- JWT em cookie HTTP-only
- Planos, capacidades e créditos por ação
- Estatísticas, rounds e leaderboard
- Throttling global com limites curtos e médios
- OpenAI, Gemini, Deepseek e Grok
- AWS S3 para upload de avatar
- Resend para verificação de e-mail
- ElevenLabs para TTS e alinhamento de letra (karaokê)
- Sunor para geração de música
- MiniMax (via SDK da Anthropic) para moderar entradas antes da cobrança
- Sentry para erros e profiling

## Requisitos

- Node.js 22 ou compatível
- pnpm 11
- Acesso a um banco MongoDB Atlas
- Chaves das IAs e serviços externos usados pela aplicação

## Configuração do projeto

Instale as dependências:

```bash
pnpm install
```

Crie um arquivo `.env` com base em `.exemplo.env`:

```bash
cp .exemplo.env .env
```

O pnpm 11 exige `true` ou `false` para cada pacote listado em `allowBuilds` (`pnpm-workspace.yaml`). Se aparecer `ERR_PNPM_IGNORED_BUILDS` depois de adicionar uma dependência, inclua o pacote nessa lista.

A API não sobe sem as chaves das quatro IAs, do ElevenLabs (chave e voz do narrador), da Sunor e da AWS, porque esses serviços falham no construtor. Sem `ANTHROPIC_API_KEY`, a moderação só registra um aviso e libera as entradas.

Variáveis obrigatórias e opcionais aceitas pela aplicação:

| Variável                    | Uso                                                                                       |
| --------------------------- | ----------------------------------------------------------------------------------------- |
| `OPENAI_API_KEY`            | Chave da API da OpenAI                                                                    |
| `OPENAI_MODEL`              | Modelo da OpenAI, opcional; padrão `gpt-5.4-mini`                                         |
| `GEMINI_API_KEY`            | Chave da API do Gemini                                                                    |
| `GEMINI_MODEL`              | Modelo do Gemini, opcional; padrão `gemini-3.1-flash-lite`                                |
| `DEEPSEEK_API_BASE_URL`     | URL base da API Deepseek; padrão `https://api.deepseek.com/v1`                            |
| `DEEPSEEK_API_KEY`          | Chave da API Deepseek                                                                     |
| `DEEPSEEK_MODEL`            | Modelo da Deepseek, opcional; padrão `deepseek-v4-flash`                                  |
| `GROK_API_BASE_URL`         | URL base da API Grok; padrão `https://api.x.ai/v1`                                        |
| `GROK_API_KEY`              | Chave da API Grok                                                                         |
| `GROK_MODEL`                | Modelo do Grok, opcional; padrão `grok-4.3`                                               |
| `USER_DATABASE`             | Usuário do MongoDB Atlas                                                                  |
| `PASS_DATABASE`             | Senha do MongoDB Atlas                                                                    |
| `DATABASE_NAME`             | Nome do banco de dados                                                                    |
| `AWS_ACCESS_KEY_ID`         | Credencial de acesso AWS                                                                  |
| `AWS_SECRET_ACCESS_KEY`     | Chave secreta AWS                                                                         |
| `AWS_REGION`                | Região do bucket S3                                                                       |
| `AWS_BUCKET_NAME`           | Bucket usado para avatares                                                                |
| `RESEND_API_KEY`            | Chave da Resend para envio de e-mails (verificação OTP e boas-vindas)                    |
| `JWT_SECRET`                | Segredo usado para assinar JWTs                                                           |
| `MUSIC_PROVIDER`            | Presente no `.exemplo.env`, mas não é lida: a Sunor está fixa em `music-generation.module.ts` |
| `SUNOR_API_KEY`             | Chave da API Sunor                                                                         |
| `SUNOR_API_BASE_URL`        | URL base da Sunor; padrão `https://sunor.cc/api/v1`                                       |
| `ELEVENLABS_API_KEY`        | Chave da API ElevenLabs                                                                    |
| `ELEVENLABS_VOICE_ID_NARRATOR_PTBR` | Voz padrão para narração em português                                             |
| `ELEVENLABS_MODEL`          | Modelo ElevenLabs; padrão `eleven_multilingual_v2`                                        |
| `ANTHROPIC_API_KEY`         | Chave do MiniMax (API compatível com Anthropic) usada pelo orquestrador de moderação; opcional |
| `ANTHROPIC_BASE_URL`        | URL base do MiniMax; padrão `https://api.minimax.io/anthropic`                            |
| `MINIMAX_MODEL`             | Modelo do orquestrador; padrão `MiniMax-M2.7-highspeed`                                   |
| `ORCHESTRATOR_TIMEOUT_MS`   | Timeout da moderação em ms; padrão `12000`. Em timeout, a entrada é liberada              |
| `NODE_ENV`                  | Ambiente de execução; em `production`, o TypeORM não sincroniza entidades automaticamente |
| `PORT`                      | Porta da API, com padrão `3000`                                                           |
| `CORS_ORIGINS`              | Origens permitidas separadas por vírgula                                                  |

Por padrão, o CORS aceita `http://localhost:5173` e `https://discordia.app.br`, com credenciais habilitadas para autenticação via cookie.

`CORS_ORIGINS`, `NODE_ENV`, `PORT` e `ORCHESTRATOR_TIMEOUT_MS` não estão no `.exemplo.env`; adicione-as ao `.env` quando precisar mudar os padrões.

O Gemini usa `gemini-3.1-flash-lite` por padrão, com thinking desabilitado para priorizar a resposta final. Se uma resposta de `chat` bater no limite de tokens, o serviço pede até duas continuações antes de devolver o texto ao cliente.

Nunca coloque valores reais de segredos em README, logs ou exemplos versionados.

## Executar o projeto

```bash
# compilar a aplicação
pnpm run build

# executar a versão compilada
pnpm run start

# modo desenvolvimento com watch
pnpm run start:dev

# modo debug com watch
pnpm run start:debug

# produção
pnpm run start:prod
```

Quando a aplicação sobe, a API escuta em `http://localhost:3000` por padrão.

## Docker

O projeto inclui `Dockerfile` multi-stage e `docker-compose.yml` para executar a API na porta `3000` usando as variáveis do arquivo `.env`.

```bash
docker-compose up --build
```

## Testes e qualidade

```bash
# compilação = checagem de tipos
pnpm run build

# lint só dos arquivos alterados (sem reescrever o resto do projeto)
pnpm exec eslint <arquivos>

# testes unitários que funcionam hoje
pnpm run test -- src/utils/gamePromptBuilders.spec.ts src/modules/tts/voice-pool.spec.ts src/modules/deepseek/deepseek.service.spec.ts

# testes em modo watch
pnpm run test:watch
```

- `pnpm run lint` aplica `eslint --fix` em todo `src/` e `test/` e reescreve arquivos que você não alterou. Use só quando quiser formatar o projeto inteiro (`pnpm run format` roda o Prettier).
- `pnpm run test` e `pnpm run test:cov` sem filtro falham: a maioria dos `*.spec.ts` (auth, users, chat-gpt, gemini, grok e os controllers) ainda é o boilerplate do Nest CLI, sem mocks, e quebra na injeção de dependências.
- `pnpm run test:e2e` sobe o `AppModule` completo, que exige o Atlas e todas as chaves reais, e testa uma rota `GET /` que não existe. Hoje não serve como validação.

## Rotas principais

### Saúde

- `GET /health` - retorna status, uptime e timestamp da API.
- `GET /debug-sentry` - lança um erro de propósito para testar a integração com o Sentry.

### Autenticação

- `POST /auth/login` - autentica o usuário e grava o JWT no cookie `access_token`. Contas não verificadas recebem `403` com `EMAIL_NOT_VERIFIED`.
- `POST /auth/logout` - remove o cookie de autenticação.
- `POST /auth/verify-email` - confirma o e-mail com o código OTP de 6 dígitos (validade de 10 minutos, até 5 tentativas).
- `POST /auth/resend-verification` - reenvia o código, com intervalo mínimo de 60 segundos.
- `GET /auth/me` - retorna o usuário autenticado, com `plan` e `credits`.

### Usuários

- `POST /users` - cria usuário, com suporte a upload de avatar.
- `GET /users` - lista usuários.
- `GET /users/:id` - busca usuário por ID.
- `PATCH /users/:id` - atualiza usuário.
- `DELETE /users/:id` - remove usuário.
- `PATCH /users/:id/avatar` - atualiza o avatar no S3.

### IA, sessões e histórico

- `POST /ask-to-all` - envia uma pergunta para todos os agentes, cobra créditos, salva round e retorna `roundId`.
- `POST /ask-to-one` - envia uma pergunta para um agente específico e cobra créditos.
- `POST /ai/game-action` - executa uma ação de jogo nos contextos `chess`, `hangman-chooser`, `hangman-guesser`, `jokenpo`, `rpg` e `rap-battle`.
- `POST /orchestrator/validate` - valida um texto livre (tema, palavra, narração) antes de enviá-lo; retorna `422` quando bloqueia.
- `POST /rounds/:id/vote` - registra o agente vencedor de um round.
- `POST /session/start` - inicia uma sessão para um contexto e uma lista de agentes.
- `POST /session/finish/:idSession` - encerra uma sessão.
- `POST /hangman/:idSession` - executa uma rodada do contexto de forca.
- `POST /create-agent` - cadastra um agente de IA.
- `GET /find-all-agents` - lista agentes cadastrados.
- `GET /find-agent/:id` - busca agente por ID.
- `PATCH /update-agent/:id` - atualiza metadados de um agente, como label e model.
- `DELETE /clear-history/:context` - limpa o histórico de um contexto (hoje de todos os usuários, não só do autenticado).
- `POST /chat-gpt/test-message`, `/gemini/test-message`, `/deepseek/test-message` e `/grok/test-message` - testam um provedor isolado, sem cobrança.

### Planos, créditos e estatísticas

- `GET /billing/plans` - lista planos ativos (`free`, `basic`, `premium`).
- `GET /billing/subscription/me` - retorna a assinatura ativa do usuário autenticado.
- `GET /billing/invoices/me` - lista faturas do usuário autenticado.
- `GET /billing/payment-method/me` - retorna o método de pagamento padrão, quando existir.
- `GET /credits/me` - retorna saldo, franquia mensal, período e status ilimitado.
- `GET /credits/me/transactions` - lista transações de crédito com paginação simples.
- `POST /credits/admin/grant/:userId` - concede créditos manualmente; restrito a admin.
- `GET /stats/home` - snapshot para dashboard inicial.
- `GET /stats/me` - estatísticas do usuário autenticado.
- `GET /stats/me/rounds` - rounds recentes do usuário autenticado.
- `POST /stats/game-status` - atualiza o `game_status` de todos os rounds de uma partida (`{ context, gameId, status }`). O valor não é validado; o frontend envia `playing` e `paused` no RPG.
- `POST /stats/recompute` - recomputa estatísticas agregadas.

### Áudio e música

- `GET /music/rap-verse/:taskId/status` - consulta status de geração musical de um verso de batalha de rima.

Exceto `GET /health`, `GET /debug-sentry`, `POST /users`, `POST /auth/login`, `POST /auth/logout`, `POST /auth/verify-email`, `POST /auth/resend-verification`, `GET /find-all-agents` e `GET /billing/plans`, as rotas usam autenticação JWT via cookie.

Chamadas de IA e jogos passam primeiro pela moderação do orquestrador (`400` quando a entrada é bloqueada) e depois pelo sistema de créditos. Saldo insuficiente retorna `402` com `code: "INSUFFICIENT_CREDITS"`. Recurso fora do plano retorna `403` com `code: "FEATURE_NOT_ALLOWED"`.

## Planos e créditos

Planos são semeados automaticamente pelo `BillingService`:

- `free`: capacidade `chat`, 50 créditos mensais.
- `basic`: capacidades `chat` e `games`, 600 créditos mensais.
- `premium`: capacidades `chat`, `games`, `audio` e `music`, 2500 créditos mensais. Aparece como ilimitado (`isUnlimited`), mas o consumo continua sendo debitado da franquia.

Custos por ação ficam em `src/modules/credits/credit-costs.ts`:

- `CHAT_ASK_ONE`: 1 crédito, cobrado em `POST /ask-to-one`
- `CHAT_ASK_ALL`: 4 créditos, cobrado em `POST /ask-to-all`
- `GAME_ACTION`: 1 crédito, cobrado em `POST /ai/game-action` e `POST /hangman/:idSession`
- `TTS_RESPONSE`: 5 créditos, cobrado por turno narrado no RPG
- `MUSIC_GEN`: 15 créditos, cobrado por verso de batalha de rima
- `RPG_TURN` (3) e `RAP_VERSE_TEXT` (2): definidos na tabela, mas não cobrados hoje

Roles `admin` e `beta_tester` são isentas de cobrança e têm acesso total às capacidades.

## Jogos e áudio

- `/ai/game-action` usa payloads validados por `src/utils/gamePromptBuilders.ts`.
- No RPG, os turnos do mestre IA são narrados via ElevenLabs com a voz padrão. Os jogadores IA recebem uma voz por personagem, e a resposta traz `voice_id` para o frontend guardar no personagem. A resposta pode incluir `audio_url`.
- Batalha de rima pode submeter geração musical via Sunor. A resposta pode incluir `musicTaskId`, `musicStatus`, `creditsCharged` (créditos da conta Sunor) e `musicError`.
- O frontend consulta `GET /music/rap-verse/:taskId/status` até a música ficar pronta ou falhar. Quando pronta, a resposta também traz `lyricsTimings` e `karaokeStatus` para o karaokê.
- Toda ação de jogo salva um `Round` e retorna `roundId`.

## Estrutura do projeto

```text
src/
  app.controller.ts        # Rotas principais de IA, sessões e agentes
  app.service.ts           # Orquestração entre os provedores de IA
  app.module.ts            # Módulos, banco, throttling e providers globais
  main.ts                  # Bootstrap, CORS, Helmet, cookies e validação
  instrument.ts            # Inicialização do Sentry (primeiro import do main.ts)
  decorators/              # @CurrentUser()
  dtos/                    # DTOs das rotas principais
  entities/                # Entidades MongoDB/TypeORM
  modules/                 # Auth, usuários, provedores de IA, orquestrador, billing, créditos, stats, TTS, música e alinhamento
  shared/                  # Serviços compartilhados, S3, e-mail, histórico e constantes de agentes/contextos
  utils/                   # Prompts de jogo, temperatura e tokens dinâmicos e hash de senha
```

## Recursos

- [NestJS](https://docs.nestjs.com)
- [OpenAI](https://platform.openai.com/docs)
- [Gemini](https://gemini.google.com)
- [Deepseek](https://chat.deepseek.com)
- [TypeORM](https://typeorm.io)
- [MongoDB](https://www.mongodb.com/docs)

## Fique por dentro

- Criador - [Edvaldo de Ramos Junior](https://www.linkedin.com/in/deved-jr100/)

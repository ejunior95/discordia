---
paths:
  - "src/app.service.ts"
  - "src/app.controller.ts"
  - "src/modules/chat-gpt/**"
  - "src/modules/gemini/**"
  - "src/modules/deepseek/**"
  - "src/modules/grok/**"
  - "src/modules/minimax/**"
  - "src/modules/orchestrator/**"
  - "src/shared/**"
---

# Orquestração de IAs, histórico e moderação

## Contrato dos provedores competidores

Cada service em `src/modules/{chat-gpt,gemini,deepseek,grok}/` implementa:

```ts
execute(context: ChatContext, question: string, history: { role: 'user' | 'assistant'; content: string }[]): Promise<{ response: string }>
getModelName(): string   // usado por seedDefaultAgents e exibido no front
```

- O system prompt vem de `getCustomContent(context, agent)`; temperatura e max tokens vêm de `dynamicTemperature` e `dynamicMaxTokens` (`src/utils/getCustomContent.ts`).
- Detalhes de SDK, URL e modelo ficam dentro do service do provedor. `AppService` só conhece o record `providers`.
- `ALLOWED_AGENTS_MODELS`, `AgentModel`, `isAgentModel` e `isChatContext` (`global.service.ts`) não são usados hoje.

## Fluxos do `AppService`

- `askToAll(question, userId)`:
  1. Pega o histórico com `historyService.getRecent(userId, 10, 'chat')`.
  2. Chama os 4 provedores com `Promise.allSettled`; a falha de um não derruba os outros.
  3. Persiste um `Round` e chama `statsService.incrementOnNewRound`.
  4. Retorna `{ roundId, responses }`.
- `askToOne` usa o mesmo histórico de 10 mensagens e retorna `{ [agent]: { response } }`.
- `askGameAction(context, agent, payload, userId)`, nesta ordem:
  1. Monta o prompt com `buildGameActionPrompt` e chama `provider.execute(context, prompt, [])`, **sem histórico**.
  2. `statsService.incrementOnGameAction`; uma falha aqui só gera log.
  3. Grava o History do usuário com `summarizeGameAction`.
  4. **Persiste o `Round`** com os metadados de `extractGameMeta` (`game_id`, `theme`, `scenario`, `scenarioLabel`, `game_status`, `game_detail`).
  5. Ramifica: RPG com TTS, rap-battle com música, ou o caminho genérico, que grava o History do assistant.
  6. Retorna `{ roundId, [agent]: { response, ...extras } }`.
- O fluxo legado `POST /hangman/:idSession` usa o primeiro agente da sessão e uma janela de 100 mensagens de histórico.
- Detalhes de RPG e rap estão em `.claude/rules/audio.md` e nas skills `rpg-pipeline` e `rap-battle-pipeline` da raiz do workspace.

## Histórico (`src/shared/history.service.ts`)

- `add(context, userId, role, content, agentName?, audio?)` grava o `agent_id` resolvido pelo nome e devolve o id do History.
- `getRecent(userId, n, context)` devolve as `n` mensagens mais recentes, em ordem cronológica.
- `clear(context)` apaga o contexto de **todos** os usuários. Não use para limpar o histórico de um usuário só: filtre por `user_id`.

## Orquestrador / moderação (`src/modules/orchestrator/`)

- `OrchestratorGuard` age nas rotas com `@OrchestratorTarget('chat' | 'game-action' | 'hangman')`.
  - Extrai os textos a validar em `extractTargets`: `question` no chat; `payload.theme` no rap; `payload.category` no hangman-chooser; textos da campanha no RPG.
  - Um bloqueio retorna 400.
- `POST /orchestrator/validate` (`OrchestratorValidateDto`) valida um texto avulso para o front e retorna 422 quando bloqueia.
- `OrchestratorService`:
  - Roda checagens locais primeiro: texto vazio, mais de 4000 caracteres, caracteres repetidos, sem letras, regex de prompt injection e regras por tipo.
  - Depois consulta o MiniMax, via `@anthropic-ai/sdk` apontado para `ANTHROPIC_BASE_URL`, com timeout de 12s (`ORCHESTRATOR_TIMEOUT_MS`).
  - É **fail-open**: timeout ou resposta impossível de parsear contam como `ok`.
- `classifyNameGender(name)` escolhe o gênero da voz dos personagens de RPG.
- Um tipo novo de validação precisa entrar em `ORCHESTRATOR_TARGET_KINDS`, nas regras do service, na extração do guard (se vier de game-action) e em `OrchestratorTargetKind` no front.

## Agentes no banco

- `seedDefaultAgents()` faz o upsert de um `IA_Agent` por provedor (`name`, `label`, `model`) no boot.
- `GET /find-all-agents` (público) alimenta os nomes e modelos exibidos no front (`AgentsProvider` / `useAgentDisplay`).

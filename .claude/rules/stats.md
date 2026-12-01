---
paths:
  - "src/modules/stats/**"
  - "src/entities/stats.entity.ts"
  - "src/entities/round.entity.ts"
---

# Estatísticas e ranking

O procedimento de auditoria e de mudança de regra está na skill `stats-vote-flow`, na raiz do workspace.

## Regra de ouro

- `wins` de um agente **só** aumenta por voto: `POST /rounds/:id/vote` → `AppService.voteOnRound` → `statsService.incrementOnVote(agent, votedAt, context)`.
  - O voto exige ser dono do round: 404 se não existe, 403 se não é dono, 409 se já votou. O update é atômico, com filtro `winner_agent: null`.
- Uma ação de jogo é **participação**, não vitória. `incrementOnGameAction(context, agent)` só atualiza `rounds`, `gamesRounds`, `rpgBattles` e `rapBattles`.
- Um voto válido exige `winner_agent` **e** `voted_at` no Round. Nunca conte vitória por um campo só.
- Sempre passe `context` para `incrementOnVote`; é o que separa `chatVotes` de `gameVotes`.

## Contextos

- `GAME_CONTEXTS` (um `Set`) tem `rpg`, `rap-battle`, `chess`, `jokenpo`, `hangman-chooser` e `hangman-guesser`. `GAME_LABELS` dá o rótulo de cada um. Sem contexto, ou com `chat`, o round conta como pergunta de chat.
- Em `computeTotals`, `rpg` e `rap-battle` agrupam por `game_id` (uma partida ou campanha), enquanto chess, jokenpo e hangman contam um por round (`miniGames`).
- Contexto novo: atualize `GAME_CONTEXTS`, `GAME_LABELS`, `computeTotals`, o feed de atividade recente e `recompute()`, além de `HomeTotals` no front.

## Snapshot da home (`getHomeSnapshot(userId?)`)

- O controller resolve `?scope=user` passando `user.id`. Sem scope, o snapshot é global.
- Global: `leaderboard` e `weekly` vêm do documento agregado `Stats` (`scope: 'global'`), mantido de forma incremental. `totals`, `iaOfWeek` e `recent` vêm dos rounds.
- User: tudo é recomputado dos rounds do usuário. Não use o documento agregado nesse caminho.
- O caminho global carrega **todos** os rounds na memória. Evite piorar isso; prefira agregação no Mongo.
- O formato tem que bater 1:1 com `HomeSnapshot` em `discordia-front/src/features/home/home.types.ts`.

## Streak e recompute

- `streak` é por agente e sequencial no tempo: um voto num agente zera o streak de todos os outros.
- `POST /stats/recompute` reconstrói `byAgent` e `weekly` com os rounds ordenados por `voted_at`. `gamesRounds`, `rpgBattles` e `rapBattles` vêm dos History do assistant em `GAME_CONTEXTS`.
- Toda mudança em `incrementOnNewRound`, `incrementOnGameAction` ou `incrementOnVote` precisa da mesma mudança em `recompute()`. Senão o tempo real e o recompute divergem.
- Hoje o `recompute` só exige JWT: falta checar admin.

## Status de partida

- `POST /stats/game-status` chama `updateGameStatus` com `{ context, gameId, status }`.
- Ele atualiza `game_status` em todos os rounds daquela partida do usuário. Não cobra crédito e não conta voto.
- O body não tem DTO (tipo inline).

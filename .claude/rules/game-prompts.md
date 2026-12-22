---
paths:
  - "src/utils/gamePromptBuilders*.ts"
  - "src/utils/getCustomContent.ts"
---

# Prompts e payloads de jogo

`src/utils/gamePromptBuilders.ts` é o contrato entre os hooks de jogo do front (`discordia-front/src/features/<jogo>/hooks/`) e `POST /ai/game-action`. Mudou um payload aqui? Mude o hook correspondente na mesma tarefa.

## API do módulo

- Exportados:
  - `GameActionContext`, que é `Exclude<ChatContext, 'chat'>`;
  - `buildGameActionPrompt(context, agent, payload)`;
  - `summarizeGameAction(context, payload)`: o texto que vai para o History do usuário;
  - `extractGameMeta(context, payload, response?)`: devolve `GameMeta` para o Round;
  - `buildMasterPrompt` e `buildPlayerPrompt`;
  - os builders de cada jogo (`buildIAWordPrompt`, `buildIAGuessPrompt`, `buildChessMovePrompt`, `buildJokenpoPrompt`, `buildRapPrompt`).
- Privados: os parsers (`parseChessPayload`, `parseJokenpoPayload`, `parseRapPayload`, `parseRpgCampaign`) e os helpers `require*` e `optionalString`.
- Payload inválido lança `BadRequestException` com mensagem em pt-BR. Use os helpers `require*` em vez de validar à mão.

## Payload por contexto

| Contexto | Campos |
|---|---|
| `hangman-chooser` | `category`, `usedWords: string[]` |
| `hangman-guesser` | `category`, `pattern`, `wrongLetters: string[]`, `triedLetters: string[]` |
| `chess` | `fen`, `pgn`, `side: 'w' \| 'b'`, `level` (chave de `CHESS_LEVELS`), `lastInvalid?` |
| `jokenpo` | `history: { user, ai }[]`, com valores `rock \| paper \| scissors` |
| `rap-battle` | `agent?` (padrão: o agente da rota), `opponent`, `theme`, `roundIndex: 1 \| 2 \| 3`, `previousOpponentVerse?`, `previousOwnVerse?`, mais `battleId` e `voiceGender?: 'male' \| 'female'`, que o parser ignora mas o `AppService` e `extractGameMeta` usam |
| `rpg` | `campaign` com `id`, `scenario` (`fantasy \| sci-fi \| horror \| custom`), `master`, `characters[]`, `turns[]`, além de `players`, `turnOrder`, `currentTurnIndex`, `status` e `customPrompt?` |

## Regras

- `extractGameMeta` alimenta as estatísticas por partida:
  - `rap-battle`: `gameId = payload.battleId`, mais `theme` e `gameDetail.roundIndex`.
  - `rpg`: `gameId = campaign.id`, mais `scenario`, `scenarioLabel` e `gameStatus`.
  - Sem um `gameId` estável, o stats conta cada turno como uma partida diferente.
- RPG: com `campaign.master === agent` o prompt é `buildMasterPrompt`; senão, `buildPlayerPrompt(campaign, agent)`.
  - Só o prompt do mestre pede as tags `[HP Nome ±N]`.
  - O backend **não** parseia essas tags. Quem aplica o HP é o front (`parseHpTags` em `discordia-front/src/features/rpg/rpg.constants.ts`).
  - Não coloque as tags no prompt de jogador.
- Contexto novo:
  - um `case` em `buildGameActionPrompt` e em `summarizeGameAction`;
  - um ramo em `extractGameMeta` se houver partida;
  - uma entrada em `dynamicTemperature` e `dynamicMaxTokens`, que são `Record<ChatContext, number>`, então o TS acusa se faltar.
  - Use a skill `/add-game-context` para o resto.
- Temperaturas atuais: 0.7 em geral, 0.8 em `rpg` e `rap-battle`. Max tokens: 5000 em geral, 300 no xadrez e 100 no jokenpo.

## Validação

`pnpm run test -- src/utils/gamePromptBuilders.spec.ts`. Esse spec cobre parsers, prompts e invariantes de tokens. Atualize-o quando um payload ou prompt mudar.

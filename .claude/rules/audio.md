---
paths:
  - "src/modules/tts/**"
  - "src/modules/music-generation/**"
  - "src/modules/alignment/**"
---

# Áudio: TTS do RPG e música do rap

O fluxo completo, com o lado do front, está nas skills `rpg-pipeline` e `rap-battle-pipeline`, na raiz do workspace.

## TTS (ElevenLabs), usado no RPG

- `ElevenLabsService.synthesize(text, { voiceId? })` devolve `{ buffer, mimeType, voiceId, model }`. Sem `voiceId`, usa `ELEVENLABS_VOICE_ID_NARRATOR_PTBR`, que é a voz do mestre.
- Em `AppService.askGameAction`, com `context === 'rpg'` e `response.trim()` não vazio:
  - **Turno do mestre** (`campaign.master === agent`): cobra `TTS_RESPONSE` e sintetiza com a voz padrão.
  - **Turno de jogador IA:** usa `resolveRpgCharacterVoiceId(campaign, agent)`. Reaproveita `character.voiceId`; se não houver, classifica o gênero com `OrchestratorService.classifyNameGender` e escolhe uma voz em `voice-pool.ts` (`pickCharacterVoice`), evitando as vozes de outros personagens. Se encontrar uma voz, cobra `TTS_RESPONSE`, sintetiza e retorna `voice_id`.
  - Upload em `rpg-audio/{userId}/{uuid}.mp3` via `S3Service.uploadBuffer`. Depois grava o History do assistant com `audioUrl` e `audioMeta`.
  - Se a síntese ou o upload falharem: `refund(TTS_RESPONSE)`, **sem** History do assistant, e `throw`. O Round já foi salvo antes e fica sem áudio.
- O backend **não** grava `voiceId` na campanha. Quem persiste o `voice_id` retornado em `character.voiceId` é o front.
- `voice-pool.spec.ts` cobre a escolha de voz: `pnpm run test -- src/modules/tts/voice-pool.spec.ts`.

## Música (Sunor), usada no rap-battle

- O provider é fixo (`SunorProvider`, via `MUSIC_PROVIDER_TOKEN` em `music-generation.module.ts`), e a env `MUSIC_PROVIDER` é ignorada. Para trocar de provedor, implemente `IMusicGenerationProvider` (`providers/music-provider.interface.ts`).
- Em `askGameAction`, com `response.trim()` não vazio, a ordem é:
  1. Cobra `MUSIC_GEN`.
  2. Grava o History do assistant e guarda o `historyId`.
  3. Chama `createRapVerseTask(historyId, verso, theme, userId, voiceGender)`.
- `createRapVerseTask` **nunca lança**. Ela captura o próprio erro e devolve `{ musicStatus: 'failed', musicError }`.
  - Bug atual: o `refund(MUSIC_GEN)` no `catch` do `AppService` é código morto, e o usuário perde 15 créditos quando a submissão falha.
  - Para corrigir: estornar quando `musicStatus === 'failed'`.
- O retorno é **plano**: `{ roundId, [agent]: { response, musicTaskId?, musicStatus: 'pending' | 'failed', creditsCharged?, musicError? } }`.
  - `creditsCharged` são créditos **da conta Sunor**, não do usuário.
- Polling: `GET /music/rap-verse/:taskId/status` chama `pollAndFinalize(taskId, userId)`.
  - Retorna `{ status: 'ready' | 'processing' | 'failed', audio_url?, error?, lyricsTimings?, karaokeStatus? }`.
  - Confere se a task é do usuário. Quando fica pronta, baixa o clipe, sobe em `rap-audio/{userId}/{uuid}.mp3` e grava `audio_url` e `audio_meta` no History.
  - Tem que continuar **gratuito** e idempotente: depois de pronta, a task devolve o que já está no History.
- O karaokê (`alignment`, via `ElevenLabsAlignmentProvider`) roda depois do upload. Se falhar, só `karaokeStatus` vira `failed`; o áudio continua válido.

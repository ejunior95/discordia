# syntax=docker/dockerfile:1

# --- Base: Node + pnpm fixo ---
FROM node:22-alpine AS base
WORKDIR /app
ENV CI=true
# Mesma versão do campo packageManager do package.json
RUN npm i -g pnpm@11.1.2

# --- Build: instala tudo, compila e remove as devDependencies ---
FROM base AS builder
# pnpm-workspace.yaml precisa entrar antes do install: ele tem o allowBuilds,
# sem o qual o pnpm 11 falha com ERR_PNPM_IGNORED_BUILDS
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY . .
RUN pnpm build && pnpm prune --prod

# --- Runtime: só o necessário, sem pnpm e sem root ---
FROM node:22-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
# PORT não é fixado aqui: o Railway injeta o seu e o main.ts usa 3000 por padrão

COPY --from=builder --chown=node:node /app/package.json ./
COPY --from=builder --chown=node:node /app/node_modules ./node_modules
COPY --from=builder --chown=node:node /app/dist ./dist

USER node
EXPOSE 3000
CMD ["node", "dist/main"]

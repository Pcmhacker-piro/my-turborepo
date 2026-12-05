# syntax=docker/dockerfile:1

FROM node:24-slim AS base
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
RUN apt-get update \
  && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/* \
  && npm install -g pnpm@11.25.0
WORKDIR /app

# ==============================================================================
# Prune stage (shared turbo CLI)
# ==============================================================================
FROM base AS pruner
RUN npm install -g turbo@2.11.13
COPY . .

# ==============================================================================
# 1. Web (Next.js)
# ==============================================================================
FROM pruner AS web-prune
RUN turbo prune web --docker

FROM base AS web-builder
COPY --from=web-prune /app/out/json/ .
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile --store-dir /pnpm/store --fetch-timeout=300000 --fetch-retries=5 --network-concurrency=4
COPY --from=web-prune /app/out/full/ .
RUN DATABASE_URL="postgresql://dummy:dummy@localhost:5432/dummy" pnpm --filter @repo/db db:generate
# Provide DATABASE_URL at build time if Next.js prerenders pages that query Prisma
ARG DATABASE_URL
ENV DATABASE_URL=$DATABASE_URL
RUN pnpm --filter web build

FROM base AS web
ENV NODE_ENV=production
RUN groupadd --system --gid 1001 nodejs \
  && useradd --system --uid 1001 --gid nodejs nextjs
WORKDIR /app
COPY --from=web-builder --chown=nextjs:nodejs /app/ ./
USER nextjs
EXPOSE 3000
CMD ["pnpm", "--filter", "web", "start"]

# ==============================================================================
# 2. HTTP Server (Express)
# ==============================================================================
FROM pruner AS http-prune
RUN turbo prune http-server --docker

FROM base AS http-builder
COPY --from=http-prune /app/out/json/ .
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile --store-dir /pnpm/store --fetch-timeout=300000 --fetch-retries=5 --network-concurrency=4
COPY --from=http-prune /app/out/full/ .
RUN DATABASE_URL="postgresql://dummy:dummy@localhost:5432/dummy" pnpm --filter @repo/db db:generate
RUN pnpm turbo build --filter=http-server

FROM base AS http-server
ENV NODE_ENV=production
ENV PORT=3001
RUN groupadd --system --gid 1001 nodejs \
  && useradd --system --uid 1001 --gid nodejs appuser
WORKDIR /app
COPY --from=http-builder --chown=appuser:nodejs /app/ ./
USER appuser
EXPOSE 3001
CMD ["node", "--experimental-strip-types", "apps/http-server/dist/index.js"]

# ==============================================================================
# 3. WebSocket Server (ws)
# ==============================================================================
FROM pruner AS ws-prune
RUN turbo prune ws-server --docker

FROM base AS ws-builder
COPY --from=ws-prune /app/out/json/ .
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile --store-dir /pnpm/store --fetch-timeout=300000 --fetch-retries=5 --network-concurrency=4
COPY --from=ws-prune /app/out/full/ .
RUN DATABASE_URL="postgresql://dummy:dummy@localhost:5432/dummy" pnpm --filter @repo/db db:generate
RUN pnpm turbo build --filter=ws-server

FROM base AS ws-server
ENV NODE_ENV=production
RUN groupadd --system --gid 1001 nodejs \
  && useradd --system --uid 1001 --gid nodejs appuser
WORKDIR /app
COPY --from=ws-builder --chown=appuser:nodejs /app/ ./
USER appuser
EXPOSE 8002
CMD ["node", "--experimental-strip-types", "apps/ws-server/dist/index.js"]

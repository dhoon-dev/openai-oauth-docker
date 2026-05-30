# syntax=docker/dockerfile:1

ARG BUN_VERSION=1.2.18
FROM oven/bun:${BUN_VERSION} AS source

ARG OPENAI_OAUTH_REPO=https://github.com/EvanZhouDev/openai-oauth.git
ARG OPENAI_OAUTH_REF=main

WORKDIR /src

RUN apt-get update \
	&& apt-get install -y --no-install-recommends ca-certificates git \
	&& rm -rf /var/lib/apt/lists/*

RUN git init . \
	&& git remote add origin "${OPENAI_OAUTH_REPO}" \
	&& git fetch --depth 1 origin "${OPENAI_OAUTH_REF}" \
	&& git checkout --detach FETCH_HEAD \
	&& rm -rf .git

FROM source AS deps

RUN bun install

FROM deps AS build

RUN cd packages/openai-oauth \
	&& bunx tsup src/index.ts src/cli.ts --format esm --outDir dist --clean

FROM oven/bun:${BUN_VERSION} AS runtime

WORKDIR /app

ENV NODE_ENV=production
ENV CODEX_HOME=/data/.codex
ENV OPENAI_OAUTH_HOST=0.0.0.0
ENV OPENAI_OAUTH_PORT=10531
ENV OPENAI_OAUTH_FILE=/data/.codex/auth.json

COPY --from=deps --chown=bun:bun /src/node_modules ./node_modules
COPY --from=build --chown=bun:bun /src/package.json ./package.json
COPY --from=build --chown=bun:bun /src/packages/openai-oauth/package.json ./packages/openai-oauth/package.json
COPY --from=build --chown=bun:bun /src/packages/openai-oauth/dist ./packages/openai-oauth/dist
COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/openai-oauth-entrypoint

RUN mkdir -p /data/.codex \
	&& chown -R bun:bun /data

USER bun
EXPOSE 10531
VOLUME ["/data/.codex"]

ENTRYPOINT ["openai-oauth-entrypoint"]

#!/usr/bin/env sh
set -eu

set -- \
	--host "${OPENAI_OAUTH_HOST:-0.0.0.0}" \
	--port "${OPENAI_OAUTH_PORT:-10531}" \
	--oauth-file "${OPENAI_OAUTH_FILE:-/data/.codex/auth.json}" \
	"$@"

if [ -n "${OPENAI_OAUTH_MODELS:-}" ]; then
	set -- --models "${OPENAI_OAUTH_MODELS}" "$@"
fi

if [ -n "${OPENAI_OAUTH_CODEX_VERSION:-}" ]; then
	set -- --codex-version "${OPENAI_OAUTH_CODEX_VERSION}" "$@"
fi

if [ -n "${OPENAI_OAUTH_BASE_URL:-}" ]; then
	set -- --base-url "${OPENAI_OAUTH_BASE_URL}" "$@"
fi

if [ -n "${OPENAI_OAUTH_CLIENT_ID:-}" ]; then
	set -- --oauth-client-id "${OPENAI_OAUTH_CLIENT_ID}" "$@"
fi

if [ -n "${OPENAI_OAUTH_TOKEN_URL:-}" ]; then
	set -- --oauth-token-url "${OPENAI_OAUTH_TOKEN_URL}" "$@"
fi

exec bun packages/openai-oauth/dist/cli.js "$@"

# AGENTS.md

## Project Purpose

This workspace packages [EvanZhouDev/openai-oauth](https://github.com/EvanZhouDev/openai-oauth) as a Docker image.

The local workspace is not a checkout of the upstream project. The Dockerfile fetches the upstream repository during image build using build arguments, then builds and runs the `packages/openai-oauth` CLI server.

## Important Files

- `Dockerfile`: self-contained image build. It fetches `OPENAI_OAUTH_REPO` at `OPENAI_OAUTH_REF`.
- `docker-entrypoint.sh`: converts `OPENAI_OAUTH_*` environment variables into `openai-oauth` CLI flags.
- `compose.yaml.example`: example Docker Compose service.
- `.dockerignore`: keeps local metadata and generated directories out of the Docker build context.
- `README.md`: user-facing setup and usage documentation.

## Build Arguments

- `BUN_VERSION`: Bun image tag. Current default: `1.2.18`.
- `OPENAI_OAUTH_REPO`: upstream Git repository. Current default: `https://github.com/EvanZhouDev/openai-oauth.git`.
- `OPENAI_OAUTH_REF`: upstream branch, tag, or ref. Current default: `main`.

Example:

```bash
docker build \
  -t openai-oauth:local \
  --build-arg OPENAI_OAUTH_REF=main \
  .
```

## Runtime Configuration

The container defaults to:

- Host: `0.0.0.0`
- Port: `10531`
- Auth file: `/data/.codex/auth.json`

Environment variables accepted by `docker-entrypoint.sh`:

- `OPENAI_OAUTH_HOST`
- `OPENAI_OAUTH_PORT`
- `OPENAI_OAUTH_FILE`
- `OPENAI_OAUTH_MODELS`
- `OPENAI_OAUTH_CODEX_VERSION`
- `OPENAI_OAUTH_BASE_URL`
- `OPENAI_OAUTH_CLIENT_ID`
- `OPENAI_OAUTH_TOKEN_URL`

## Auth File Notes

`openai-oauth` uses the Codex CLI `auth.json` created by `codex login`.

Mount the whole `.codex` directory as writable:

```yaml
volumes:
  - "${HOME}/.codex:/data/.codex"
```

Do not mount `auth.json` as read-only. The server refreshes OAuth tokens and writes updated token data back to the auth file. A read-only mount causes startup or refresh failures such as:

```text
EROFS: read-only file system, open '/data/.codex/auth.json'
```

## Known Upstream Build Notes

The upstream `main` branch was observed with a `bun.lock` that does not match the current package manifests. Because of that, `bun install --frozen-lockfile` fails.

The Dockerfile intentionally runs:

```bash
bun install
```

The upstream package build script also generates declaration files with `--dts`. During testing, declaration generation failed against current resolved dependencies, while the runtime JS bundle succeeded. The Dockerfile therefore builds only the JS CLI bundle:

```bash
cd packages/openai-oauth \
  && bunx tsup src/index.ts src/cli.ts --format esm --outDir dist --clean
```

Do not reintroduce `bun run build` or `--dts` unless the upstream lockfile and types are fixed and the image build is re-tested.

## Verification Commands

Validate Compose syntax:

```bash
docker compose -f compose.yaml.example config --quiet
```

Start with Compose:

```bash
docker compose -f compose.yaml.example up --build -d
```

Check service status:

```bash
docker compose -f compose.yaml.example ps
```

Check logs:

```bash
docker compose -f compose.yaml.example logs --no-color --tail=120
```

Health check:

```bash
curl -fsS http://localhost:10531/health
```

List models:

```bash
curl -fsS http://localhost:10531/v1/models
```

Minimal chat completion test:

```bash
curl -sS -X POST http://localhost:10531/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"gpt-5.4-mini","messages":[{"role":"user","content":"Reply with exactly: oauth-ok"}],"max_tokens":16}'
```

Stop Compose:

```bash
docker compose -f compose.yaml.example down
```

## Last Verified Behavior

The current setup was verified with Docker Compose:

- Image build succeeds from upstream `main`.
- Container starts and remains `Up`.
- Port `10531` is published.
- `/health` returns `{"ok":true,"replay_state":"stateless"}`.
- `/v1/models` returns available models.
- `/v1/chat/completions` returns a valid response.

Models observed during the last test:

- `gpt-5.5`
- `gpt-5.4`
- `gpt-5.4-mini`
- `gpt-5.3-codex`
- `gpt-5.3-codex-spark`
- `gpt-5.2`
- `codex-auto-review`

## Development Hygiene

- Keep this workspace small. Do not commit cloned upstream source trees.
- Avoid adding generated Docker config directories such as `.docker-build-config`.
- If Docker credential helper issues appear in WSL, a temporary local Docker config can be used:

```bash
mkdir -p .docker-build-config
DOCKER_CONFIG="$PWD/.docker-build-config" docker build -t openai-oauth:local .
```

- `.docker-build-config` is ignored by `.gitignore` and `.dockerignore`.

## Commit Message Rule

Use Conventional Commits:

```text
<type>(optional-scope): <description>
```

Allowed types:

- `feat`: new user-facing capability
- `fix`: bug fix
- `docs`: documentation-only change
- `chore`: maintenance, cleanup, or tooling
- `refactor`: code change without behavior change
- `test`: test or verification-related change
- `ci`: CI/CD configuration change

Guidelines:

- Use imperative mood in the description.
- Keep the first line under 72 characters when practical.
- Do not end the subject line with a period.
- Use a body when the reason for the change is not obvious.

Examples:

```text
feat: add Docker Compose packaging for openai-oauth
docs: document writable Codex auth mount
fix: keep auth directory writable for token refresh
chore: ignore local Docker build config
```

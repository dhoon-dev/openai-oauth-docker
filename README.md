# OpenAI OAuth Docker

Docker packaging for [EvanZhouDev/openai-oauth](https://github.com/EvanZhouDev/openai-oauth).

The Dockerfile does not depend on a local checkout of `openai-oauth`. During image build it fetches the configured branch or tag from GitHub, builds the CLI package, and creates a runtime image that exposes an OpenAI-compatible endpoint.

## Files

- `Dockerfile`: builds `openai-oauth` from a GitHub branch or tag.
- `docker-entrypoint.sh`: maps environment variables to CLI options.
- `compose.yaml.example`: Docker Compose example for local or server deployment.
- `.dockerignore`: keeps local metadata out of the build context.

## Build

Build from the default `main` branch:

```bash
docker build -t openai-oauth:local .
```

Build from a specific branch or tag:

```bash
docker build \
  -t openai-oauth:local \
  --build-arg OPENAI_OAUTH_REF=main \
  .
```

Available build arguments:

| Argument | Default | Description |
| --- | --- | --- |
| `BUN_VERSION` | `1.2.18` | Bun image tag used for build and runtime. |
| `OPENAI_OAUTH_REPO` | `https://github.com/EvanZhouDev/openai-oauth.git` | Source repository to fetch. |
| `OPENAI_OAUTH_REF` | `main` | Git branch, tag, or ref to build. |

## Run

The server needs a Codex `auth.json` file created by `codex login`.

```bash
docker run --rm \
  -p 10531:10531 \
  -v "$HOME/.codex:/data/.codex" \
  openai-oauth:local
```

The container mounts the whole `.codex` directory as writable because `openai-oauth` refreshes tokens and may update `auth.json`.

After startup, use this base URL:

```text
http://localhost:10531/v1
```

No API key is required by this local endpoint.

## Docker Compose

Copy the example and edit values as needed:

```bash
cp compose.yaml.example compose.yaml
```

Start the service:

```bash
docker compose up --build -d
```

Build a specific upstream ref:

```bash
OPENAI_OAUTH_REF=main docker compose up --build -d
```

Stop the service:

```bash
docker compose down
```

## Runtime Configuration

The entrypoint reads these environment variables:

| Variable | Default | CLI option |
| --- | --- | --- |
| `OPENAI_OAUTH_HOST` | `0.0.0.0` | `--host` |
| `OPENAI_OAUTH_PORT` | `10531` | `--port` |
| `OPENAI_OAUTH_FILE` | `/data/.codex/auth.json` | `--oauth-file` |
| `OPENAI_OAUTH_MODELS` | empty | `--models` |
| `OPENAI_OAUTH_CODEX_VERSION` | empty | `--codex-version` |
| `OPENAI_OAUTH_BASE_URL` | empty | `--base-url` |
| `OPENAI_OAUTH_CLIENT_ID` | empty | `--oauth-client-id` |
| `OPENAI_OAUTH_TOKEN_URL` | empty | `--oauth-token-url` |

## Smoke Tests

Health check:

```bash
curl -fsS http://localhost:10531/health
```

List models:

```bash
curl -fsS http://localhost:10531/v1/models
```

Chat completion:

```bash
curl -sS -X POST http://localhost:10531/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"gpt-5.4-mini","messages":[{"role":"user","content":"Reply with exactly: oauth-ok"}],"max_tokens":16}'
```

## Verified Locally

The current setup was tested with Docker Compose:

- Container starts successfully.
- `/health` returns `{"ok":true,"replay_state":"stateless"}`.
- `/v1/models` returns available models.
- `/v1/chat/completions` returns a valid chat completion.

## Contributing

Use Conventional Commits for commit messages. See `AGENTS.md` for the project rules and examples.

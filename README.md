# OpenClaw Setup

Run **OpenClaw** (the self-hosted AI agent gateway) in Docker on Linux or Windows, and optionally connect it to Jenkins through MCP.

| Script | Runs on | What it does |
| --- | --- | --- |
| `01-install-openclaw.sh [dir]` | Linux server | Clones OpenClaw (default `~/openclaw`) and runs its official `scripts/docker/setup.sh` with the prebuilt image |

## Before you start

- **Docker** with the Compose plugin (see [Docker-Setup](https://github.com/FINUSAM/Docker-Setup)), and `git`.
- An API key for a model provider, for example **OpenRouter** or **NVIDIA NIM**. Setup asks for it.

## Install on Linux

```bash
git clone <this-repo-url>
cd OpenClaw-Setup
chmod +x *.sh
./01-install-openclaw.sh
```

The setup script walks you through onboarding (model provider, API key) and starts the `openclaw-gateway` container.

## Day-to-day commands

Run these from the OpenClaw folder (`~/openclaw` by default):

```bash
# logs
docker compose logs -f openclaw-gateway

# health check (uses the gateway token from the container's environment)
docker compose exec openclaw-gateway sh -lc 'node dist/index.js health --token "$OPENCLAW_GATEWAY_TOKEN"'

# edit the configuration, then restart
nano ~/.openclaw/openclaw.json
docker compose restart openclaw-gateway

# shell inside the container
docker compose exec -it openclaw-gateway /bin/bash
#   openclaw config get gateway.auth.token     # show the gateway token
#   openclaw configure                         # re-run configuration
```

## Install on Windows (Docker Desktop)

1. Clone the repo:
   ```powershell
   git clone https://github.com/openclaw/openclaw.git
   cd openclaw
   ```
2. Create a `.env` file in that folder with where OpenClaw should keep its data (use forward slashes):
   ```dotenv
   OPENCLAW_CONFIG_DIR=C:/openclaw-data/.openclaw
   OPENCLAW_WORKSPACE_DIR=C:/openclaw-data/workspace
   ```
3. Onboard (asks for your model provider and API key):
   ```powershell
   docker compose run --rm --user root -e GATEWAY_MODE=local openclaw-cli onboard
   ```
4. Start the gateway:
   ```powershell
   docker compose run -d --name openclaw-gateway-root --user root -p 18789:18789 openclaw-gateway
   ```
5. Approve your device with the token shown during onboarding:
   ```powershell
   docker exec -it openclaw-gateway-root openclaw devices approve <token>
   ```

## Connect OpenClaw to Jenkins via MCP (optional)

1. In Jenkins, install the **MCP Server** plugin (*Manage Jenkins → Plugins → Available → "MCP Server" → Install → Restart*). Plugin page: https://plugins.jenkins.io/mcp-server
2. Check it answers:
   ```bash
   curl https://<jenkins-url>/mcp-health/
   ```
3. Create a Jenkins **API token** for a user with only the permissions OpenClaw needs, and encode it:
   ```bash
   echo -n "<jenkins-user>:<api-token>" | base64
   ```
4. Inside the OpenClaw container, add, test and reload the MCP server:
   ```bash
   openclaw mcp add jenkins --url "https://<jenkins-url>/mcp-server/mcp" \
     --transport streamable-http --header "Authorization=Basic <base64-value>"
   openclaw mcp probe jenkins
   openclaw mcp reload
   ```

The base64 value is the Jenkins credential itself, just encoded. Don't paste it anywhere you wouldn't paste a password.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `permission denied` on the Docker socket | Your user isn't in the `docker` group | `sudo usermod -aG docker $USER`, log in again |
| `scripts/docker/setup.sh not found` | Upstream changed its layout | Follow the current OpenClaw Docker docs |
| Gateway unreachable on 18789 | Port not published or blocked | Check `docker ps`; open the port to your own IP only |
| `openclaw mcp probe jenkins` fails | Wrong URL, plugin not installed, or bad token | Re-check step 2, regenerate the API token |

## Notes

- Keep the gateway port private (localhost, VPN or Tailscale). It controls an agent that can run tools.
- Upstream: https://github.com/openclaw/openclaw

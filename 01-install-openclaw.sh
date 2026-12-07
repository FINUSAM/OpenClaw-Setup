#!/usr/bin/env bash
# =============================================================================
# 01-install-openclaw.sh
# Install OpenClaw with Docker using the project's official setup script.
# Usage: ./01-install-openclaw.sh [install-dir]     (default: ~/openclaw)
# Needs: Docker with the Compose plugin, and git. Run as your normal user
#        (in the docker group), not root.
# =============================================================================
set -Eeuo pipefail
trap 'echo "ERROR (exit $?) at line $LINENO: $BASH_COMMAND" >&2' ERR

INSTALL_DIR="${1:-$HOME/openclaw}"
export OPENCLAW_IMAGE="${OPENCLAW_IMAGE:-ghcr.io/openclaw/openclaw:latest}"

[[ $EUID -ne 0 ]] || echo "Note: running as root. OpenClaw's config will live in /root/.openclaw."
command -v git >/dev/null 2>&1 || { echo "Install git first: sudo apt-get install -y git"; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "Docker with the Compose plugin is required (see the Docker-Setup repo)."; exit 1; }
docker info >/dev/null 2>&1 || { echo "Cannot talk to Docker. Add yourself to the docker group, then log in again."; exit 1; }

if [[ -d "$INSTALL_DIR/.git" ]]; then
  echo "==> Updating $INSTALL_DIR"
  git -C "$INSTALL_DIR" pull --ff-only
else
  echo "==> Cloning OpenClaw into $INSTALL_DIR"
  git clone --depth 1 --single-branch --no-tags https://github.com/openclaw/openclaw.git "$INSTALL_DIR"
fi

cd "$INSTALL_DIR"
[[ -x ./scripts/docker/setup.sh ]] || { echo "scripts/docker/setup.sh not found. The upstream layout may have changed; see the OpenClaw docs."; exit 1; }

echo "==> Running the official Docker setup (image: $OPENCLAW_IMAGE)"
./scripts/docker/setup.sh

echo
echo "Done. Useful commands are in README.md. Logs:"
echo "  docker compose -f $INSTALL_DIR/docker-compose.yml logs -f openclaw-gateway"

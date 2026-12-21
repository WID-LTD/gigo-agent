#!/usr/bin/env bash
# gigo-deploy-vps.sh — Bulk auto-deploy Gigo Endpoint agents to VPS fleet.
#
# Reads a list of hosts from --hosts-file or --hosts, connects via SSH,
# installs the agent, and registers each with a unique agent ID.
# Agent binaries are downloaded from GitHub Releases (WID-LTD/gigo) — no Cloudflare R2 required.
#
# Usage:
#   ./gigo-deploy-vps.sh --hosts-file hosts.txt --agent-prefix prod-vps \
#     --api https://gigo.widltd.com.ng --ssh-user root --ssh-key ~/.ssh/id_ed25519 --version v1.0.0
set -euo pipefail

HOSTS_FILE=""
HOSTS=""
AGENT_PREFIX="gigo-vps"
API_URL="https://gigo-edr.widltd.com.ng"
WID_USER_ID=""
SSH_USER="root"
SSH_KEY=""
GIGO_VERSION="v1.0.0"
GIGO_REPO=""
INSTALL_SCRIPT_URL="${API_URL}/install/agent/linux"

usage() {
  echo "Usage: $0 --hosts-file <file> | --hosts <host1,host2,...>"
  echo "       [--agent-prefix <prefix>] [--api <url>] [--wid-user-id <id>] [--ssh-user <user>] [--ssh-key <path>] [--version v1.0.0] [--repo https://github.com/WID-LTD/gigo]"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --hosts-file) HOSTS_FILE="$2"; shift 2 ;;
    --hosts) HOSTS="$2"; shift 2 ;;
    --agent-prefix) AGENT_PREFIX="$2"; shift 2 ;;
    --api) API_URL="$2"; shift 2 ;;
    --wid-user-id) WID_USER_ID="$2"; shift 2 ;;
    --ssh-user) SSH_USER="$2"; shift 2 ;;
    --ssh-key) SSH_KEY="$2"; shift 2 ;;
    --version) GIGO_VERSION="$2"; shift 2 ;;
    --repo) GIGO_REPO="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; usage ;;
  esac
done

if [[ -z "$HOSTS_FILE" && -z "$HOSTS" ]]; then
  echo "Error: --hosts-file or --hosts is required"
  usage
fi

if [[ -n "$HOSTS_FILE" ]]; then
  mapfile -t HOST_LIST < <(grep -v '^\s*#' "$HOSTS_FILE" | grep -v '^\s*$')
else
  IFS=',' read -ra HOST_LIST <<< "$HOSTS"
fi

SSH_OPTS=(-o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes)
if [[ -n "$SSH_KEY" ]]; then
  SSH_OPTS+=(-i "$SSH_KEY")
fi

INDEX=0
for HOST in "${HOST_LIST[@]}"; do
  INDEX=$((INDEX+1))
  AGENT_ID="${AGENT_PREFIX}-${INDEX}-${HOST//./-}"
  echo "==> Deploying to ${HOST} as ${AGENT_ID} (${GIGO_VERSION})"

  SSH_CMD=(ssh "${SSH_OPTS[@]+"${SSH_OPTS[@]}"}" "${SSH_USER}@${HOST}")

  # Check if agent already installed.
  if "${SSH_CMD[@]}" "systemctl is-active --quiet gigo-agent 2>/dev/null"; then
    echo "    Agent already running on ${HOST}, skipping."
    continue
  fi

  # Fetch and run installer from WID Cloud API. Binaries are served by the EDR worker.
  REPO_ARG=""
  if [[ -n "${GIGO_REPO}" ]]; then REPO_ARG="--repo '${GIGO_REPO}'"; fi
  "${SSH_CMD[@]}" "curl -fsSL '${INSTALL_SCRIPT_URL}' | sudo bash -s -- --agent-id '${AGENT_ID}' --api '${API_URL}' --wid-user-id '${WID_USER_ID:-}' --version '${GIGO_VERSION}' ${REPO_ARG}"

  echo "    Deployed ${AGENT_ID} on ${HOST}"
done

echo "==> Deployment complete. ${INDEX} hosts processed."
echo "    View agents: https://gigo.widltd.com.ng/dashboard/endpoint/agents"

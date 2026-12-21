#!/usr/bin/env bash
# gigo-agent-install.sh — Auto-install Gigo Endpoint agent on Linux VPS.
# Registers as a systemd service and starts telemetry collection.
# Binaries are served from GitHub Releases (WID-LTD/gigo) — no Cloudflare R2 required.
#
# Usage:
#   curl -sSL https://gigo.widltd.com.ng/install/agent/linux | sudo bash -s -- \
#     --agent-id <agent-id> --api https://gigo.widltd.com.ng \
#     --wid-user-id <wid-user-id> --labels env=production --version v1.0.0
set -euo pipefail

AGENT_ID=""
API_URL="https://gigo-edr.widltd.com.ng"
WID_USER_ID=""
LABELS=""
DATA_DIR="/var/lib/gigo-agent"
BIN_DIR="/usr/local/bin"
SERVICE_NAME="gigo-agent"
CONFIG_DIR="/etc/gigo-agent"
GIGO_VERSION="v1.0.0"
GIGO_REPO=""

usage() {
  echo "Usage: $0 --agent-id <id> [--api <url>] [--wid-user-id <id>] [--labels k=v,k2=v2] [--data-dir <path>] [--version v1.0.0] [--repo https://github.com/WID-LTD/gigo]"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent-id) AGENT_ID="$2"; shift 2 ;;
    --api) API_URL="$2"; shift 2 ;;
    --wid-user-id) WID_USER_ID="$2"; shift 2 ;;
    --labels) LABELS="$2"; shift 2 ;;
    --data-dir) DATA_DIR="$2"; shift 2 ;;
    --version) GIGO_VERSION="$2"; shift 2 ;;
    --repo) GIGO_REPO="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; usage ;;
  esac
done

if [[ -z "$AGENT_ID" ]]; then
  echo "Error: --agent-id is required"
  usage
fi

ARCH=$(uname -m)
case "$ARCH" in
  x86_64) ARCH="amd64" ;;
  aarch64) ARCH="arm64" ;;
esac

if [[ -n "$GIGO_REPO" ]]; then
  BIN_URL="${GIGO_REPO}/releases/download/${GIGO_VERSION}/gigo-agent-linux-${ARCH}"
else
  BIN_URL="${API_URL}/install/agent/gigo-agent-linux-${ARCH}"
fi

echo "==> Downloading Gigo Endpoint agent ${GIGO_VERSION} from ${BIN_URL}"
mkdir -p "$BIN_DIR" "$CONFIG_DIR" "$DATA_DIR"
curl -fsSL "$BIN_URL" -o "$BIN_DIR/gigo-agent"
chmod +x "$BIN_DIR/gigo-agent"

# Write environment file.
cat > "$CONFIG_DIR/env" <<EOF
GIGO_API_BASE_URL=${API_URL}
GIGO_AGENT_ID=${AGENT_ID}
GIGO_WID_USER_ID=${WID_USER_ID}
GIGO_DATA_DIR=${DATA_DIR}
GIGO_LABELS=${LABELS}
GIGO_HEARTBEAT_INTERVAL=30s
GIGO_TELEMETRY_INTERVAL=10s
GIGO_AUTO_UPDATE=true
GIGO_UPDATE_CHANNEL=stable
GIGO_VERSION=${GIGO_VERSION}
GIGO_REPO=${GIGO_REPO}
EOF

# Create systemd service.
cat > "/etc/systemd/system/${SERVICE_NAME}.service" <<EOF
[Unit]
Description=Gigo Endpoint EDR/XDR Agent
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
EnvironmentFile=${CONFIG_DIR/env}
ExecStart=${BIN_DIR}/gigo-agent --agent-id \${GIGO_AGENT_ID}
Restart=always
RestartSec=5
User=root
WorkingDirectory=${DATA_DIR}

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now "$SERVICE_NAME"

echo "==> Gigo Endpoint agent installed and running as systemd service: ${SERVICE_NAME}"
echo "    Agent ID: ${AGENT_ID}"
echo "    Version:  ${GIGO_VERSION}"
echo "    Repo:     ${GIGO_REPO}"
echo "    Status:   systemctl status ${SERVICE_NAME}"
echo "    Logs:     journalctl -u ${SERVICE_NAME} -f"

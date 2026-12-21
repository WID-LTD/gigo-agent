#!/usr/bin/env bash
# gigo-agent-install-macos.sh — Auto-install Gigo Endpoint agent on macOS.
# Registers as a launchd agent/daemon.
# Binaries are served from GitHub Releases (WID-LTD/gigo) — no Cloudflare R2 required.
#
# Usage:
#   curl -sSL https://gigo.widltd.com.ng/install/agent/macos | sudo bash -s -- \
#     --agent-id <id> --api https://gigo.widltd.com.ng --version v1.0.0
set -euo pipefail

AGENT_ID=""
API_URL="https://gigo-edr.widltd.com.ng"
WID_USER_ID=""
LABELS=""
DATA_DIR="/Library/Application Support/gigo-agent"
BIN_DIR="/usr/local/bin"
PLIST_DIR="/Library/LaunchDaemons"
PLIST_NAME="com.widltd.gigo-agent.plist"
GIGO_VERSION="v1.0.0"
GIGO_REPO=""

usage() {
  echo "Usage: $0 --agent-id <id> [--api <url>] [--wid-user-id <id>] [--labels k=v,k2=v2] [--version v1.0.0] [--repo https://github.com/WID-LTD/gigo]"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent-id) AGENT_ID="$2"; shift 2 ;;
    --api) API_URL="$2"; shift 2 ;;
    --wid-user-id) WID_USER_ID="$2"; shift 2 ;;
    --labels) LABELS="$2"; shift 2 ;;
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
  arm64) ARCH="arm64" ;;
esac

if [[ -n "$GIGO_REPO" ]]; then
  BIN_URL="${GIGO_REPO}/releases/download/${GIGO_VERSION}/gigo-agent-darwin-${ARCH}"
else
  BIN_URL="${API_URL}/install/agent/gigo-agent-darwin-${ARCH}"
fi

echo "==> Downloading Gigo Endpoint agent ${GIGO_VERSION} from ${BIN_URL}"
mkdir -p "$BIN_DIR" "$DATA_DIR"
curl -fsSL "$BIN_URL" -o "$BIN_DIR/gigo-agent"
chmod +x "$BIN_DIR/gigo-agent"

# Write env file.
cat > "$DATA_DIR/env" <<EOF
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

# Create launchd plist.
cat > "${PLIST_DIR}/${PLIST_NAME}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.widltd.gigo-agent</string>
  <key>ProgramArguments</key>
  <array>
    <string>${BIN_DIR}/gigo-agent</string>
    <string>--agent-id</string>
    <string>${AGENT_ID}</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>GIGO_API_BASE_URL</key><string>${API_URL}</string>
    <key>GIGO_AGENT_ID</key><string>${AGENT_ID}</string>
    <key>GIGO_DATA_DIR</key><string>${DATA_DIR}</string>
    <key>GIGO_LABELS</key><string>${LABELS}</string>
    <key>GIGO_HEARTBEAT_INTERVAL</key><string>30s</string>
    <key>GIGO_TELEMETRY_INTERVAL</key><string>10s</string>
    <key>GIGO_AUTO_UPDATE</key><string>true</string>
    <key>GIGO_UPDATE_CHANNEL</key><string>stable</string>
    <key>GIGO_VERSION</key><string>${GIGO_VERSION}</string>
    <key>GIGO_REPO</key><string>${GIGO_REPO}</string>
  </dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>/var/log/gigo-agent.log</string>
  <key>StandardErrorPath</key><string>/var/log/gigo-agent-error.log</string>
</dict>
</plist>
EOF

chown root:wheel "${PLIST_DIR}/${PLIST_NAME}"
chmod 644 "${PLIST_DIR}/${PLIST_NAME}"
launchctl bootstrap system "${PLIST_DIR}/${PLIST_NAME}" 2>/dev/null || launchctl load "${PLIST_DIR}/${PLIST_NAME}"

echo "==> Gigo Endpoint agent installed and running as launchd daemon."
echo "    Agent ID: ${AGENT_ID}"
echo "    Version:  ${GIGO_VERSION}"
echo "    Repo:     ${GIGO_REPO}"
echo "    Status:   launchctl print system/com.widltd.gigo-agent"
echo "    Logs:     tail -f /var/log/gigo-agent.log"

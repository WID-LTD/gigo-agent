# Gigo Endpoint Agent (install only)

Prebuilt installation artifacts for the **Gigo Endpoint (EDR/XDR)** agent
from WID LTD.

> **Installation only.** This repository contains install scripts and prebuilt
> binaries only. The agent source code is proprietary and is not published.
> Do not attempt to reverse engineer, decompile, or redistribute the binaries.

## What it is

Gigo Endpoint is a cross-platform endpoint detection and response agent for
Linux, macOS, and Windows (amd64 / arm64). The agent:

- registers with your Gigo Endpoint tenant and sends a heartbeat every 30s;
- collects process, network and watched-directory file telemetry;
- verifies every response command with HMAC-SHA256 before executing it;
- enforces IOCs locally (kills processes matching `process_name` IOCs);
- supports signed `kill_process`, `isolate_host`, `release_host`,
  `quarantine_file`, `release_file`, `collect_memory`, `run_script` and
  `update_agent` commands.

Dashboard: https://gigo-edr.widltd.com.ng

## Install with the CLI (recommended)

```bash
npm install -g gigo-cli
sudo gigo agent install --agent-id prod-vps-1
```

`gigo agent status` and `gigo agent uninstall` are also available.

## Install with the one-line scripts

Linux (systemd, as root):

```bash
curl -sSL https://gigo.widltd.com.ng/install/agent/linux | sudo bash -s -- \
  --agent-id prod-vps-1
```

macOS (launchd, as root):

```bash
curl -sSL https://gigo.widltd.com.ng/install/agent/macos | sudo bash -s -- \
  --agent-id mac-1
```

Windows (PowerShell, elevated):

```powershell
iex ((New-Object System.Net.WebClient).DownloadString('https://gigo.widltd.com.ng/install/agent/windows'))
```

Bulk VPS deployment: see `install/gigo-deploy-vps.sh`.

## Direct downloads

Binaries are published at:

`https://gigo.widltd.com.ng/install/agent/gigo-agent-<os>-<arch>[.exe]`

| File | Platform |
|---|---|
| `bin/gigo-agent-linux-amd64` | Linux x86_64 |
| `bin/gigo-agent-linux-arm64` | Linux arm64 |
| `bin/gigo-agent-darwin-amd64` | macOS Intel |
| `bin/gigo-agent-darwin-arm64` | macOS Apple Silicon |
| `bin/gigo-agent-windows-amd64.exe` | Windows x86_64 |
| `bin/gigo-agent-windows-arm64.exe` | Windows arm64 |

Verify downloads with `SHA256SUMS`:

```bash
sha256sum -c SHA256SUMS
```

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `GIGO_API_BASE_URL` | `https://gigo.widltd.com.ng` | Gigo Endpoint API base |
| `GIGO_AGENT_ID` | — | Stable agent identity (required) |
| `GIGO_WID_USER_ID` | — | WID Cloud user id (optional) |
| `GIGO_DATA_DIR` | `/var/lib/gigo-agent` | Local agent data / quarantine |
| `GIGO_HEARTBEAT_INTERVAL` | `30s` | Heartbeat interval |
| `GIGO_TELEMETRY_INTERVAL` | `10s` | Telemetry batch interval |
| `GIGO_LABELS` | — | Comma-separated `key=value` labels |

## Support

- Console: https://gigo.widltd.com.ng
- Dashboard: https://gigo-edr.widltd.com.ng
- Email: contact@widltd.com.ng

Gigo is a WID LTD product. Copyright © 2026 WID LTD. All rights reserved.

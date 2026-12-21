# gigo-agent-install.ps1 — Auto-install Gigo Endpoint agent on Windows.
# Registers as a scheduled task (system-equivalent) and starts telemetry.
# Binaries are served from GitHub Releases (WID-LTD/gigo) — no Cloudflare R2 required.
#
# Usage (PowerShell, elevated):
#   Set-ExecutionPolicy Bypass -Scope Process -Force
#   iex ((New-Object System.Net.WebClient).DownloadString('https://gigo.widltd.com.ng/install/agent/windows'))
#   Install-GigoAgent -AgentId <id> -ApiUrl https://gigo.widltd.com.ng -Version v1.0.0

param(
  [Parameter(Mandatory=$true)][string]$AgentId,
  [string]$ApiUrl = "https://gigo-edr.widltd.com.ng",
  [string]$WidUserId = "",
  [string]$Labels = "",
  [string]$DataDir = "C:\ProgramData\gigo-agent",
  [string]$BinDir = "C:\Program Files\gigo-agent",
  [string]$Version = "v1.0.0",
  [string]$Repo = ""
)

$ErrorActionPreference = "Stop"
$arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
$archSuffix = if ($arch -eq 'X64') { 'amd64' } elseif ($arch -eq 'Arm64') { 'arm64' } else { '386' }
if ($Repo -ne "") {
  $binUrl = "$Repo/releases/download/$Version/gigo-agent-windows-$archSuffix.exe"
} else {
  $binUrl = "$ApiUrl/install/agent/gigo-agent-windows-$archSuffix.exe"
}

Write-Host "==> Downloading Gigo Endpoint agent $Version from $binUrl" -ForegroundColor Cyan
New-Item -ItemType Directory -Path $BinDir -Force | Out-Null
New-Item -ItemType Directory -Path $DataDir -Force | Out-Null
$binPath = Join-Path $BinDir "gigo-agent.exe"
Invoke-WebRequest -Uri $binUrl -OutFile $binPath

# Write environment file.
$envPath = Join-Path $BinDir "gigo-agent.env"
@"
GIGO_API_BASE_URL=$ApiUrl
GIGO_AGENT_ID=$AgentId
GIGO_WID_USER_ID=$WidUserId
GIGO_DATA_DIR=$DataDir
GIGO_LABELS=$Labels
GIGO_HEARTBEAT_INTERVAL=30s
GIGO_TELEMETRY_INTERVAL=10s
GIGO_AUTO_UPDATE=true
GIGO_UPDATE_CHANNEL=stable
GIGO_VERSION=$Version
GIGO_REPO=$Repo
"@ | Set-Content -Path $envPath

# Register as a scheduled task that runs at logon and every 30 min heartbeat is internal.
$taskName = "GigoEndpointAgent"
$action = New-ScheduledTaskAction -Execute $binPath -Argument "--agent-id $AgentId"
$trigger = New-ScheduledTaskTrigger -AtLogOn
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description "Gigo Endpoint EDR/XDR Agent" | Out-Null

# Start immediately.
Start-Process -FilePath $binPath -ArgumentList "--agent-id $AgentId" -WindowStyle Hidden

Write-Host "==> Gigo Endpoint agent installed and running." -ForegroundColor Green
Write-Host "    Agent ID: $AgentId" -ForegroundColor Green
Write-Host "    Version:  $Version" -ForegroundColor Green
Write-Host "    Repo:     $Repo" -ForegroundColor Green
Write-Host "    Binary:   $binPath" -ForegroundColor Green
Write-Host "    Task:     $taskName" -ForegroundColor Green

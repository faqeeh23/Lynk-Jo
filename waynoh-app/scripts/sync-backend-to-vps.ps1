#Requires -Version 5.1
<#
.SYNOPSIS
  Pack waynoh-app/backend-api, upload to VPS ~/waynoh-app/backend, rebuild api container.

.DESCRIPTION
  - Creates tar.gz locally (excludes .env, .git, __pycache__, venv).
  - Uploads to /tmp on VPS, extracts into backend/.
  - Restores server .env, service-account.json, firebase-credentials.json if they existed.
  - Runs: docker-compose build --no-cache api && docker-compose up -d api

  Requires: OpenSSH (ssh, scp) on Windows.

.PARAMETER SshTarget
  Example: root@89.167.103.93

.PARAMETER RemoteAppRoot
  App root on server (docker-compose.yml + backend/). Example: /root/waynoh-app

.EXAMPLE
  .\sync-backend-to-vps.ps1
  .\sync-backend-to-vps.ps1 -SshTarget "root@89.167.103.93" -RemoteAppRoot "/root/waynoh-app"
#>
param(
    [string]$SshTarget = "root@89.167.103.93",
    [string]$RemoteAppRoot = "/root/waynoh-app"
)

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$WaynohApp = Split-Path -Parent $ScriptDir
$BackendApi = Join-Path $WaynohApp "backend-api"

if (-not (Test-Path $BackendApi)) {
    throw "backend-api folder not found: $BackendApi"
}

if (-not (Get-Command tar -ErrorAction SilentlyContinue)) {
    throw "tar not found. Enable Windows tar or use WSL."
}
if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
    throw "ssh not found. Install OpenSSH Client."
}
if (-not (Get-Command scp -ErrorAction SilentlyContinue)) {
    throw "scp not found. Install OpenSSH Client."
}

$tgz = Join-Path $env:TEMP ("waynoh-backend-sync-{0}.tgz" -f [Guid]::NewGuid().ToString("n").Substring(0, 8))

Write-Host "==> Packing archive from: $BackendApi"
Push-Location $BackendApi
try {
    & tar -czf $tgz `
        --exclude=".env" `
        --exclude=".git" `
        --exclude="__pycache__" `
        --exclude="*.pyc" `
        --exclude=".venv" `
        --exclude="venv" `
        -C . .
} finally {
    Pop-Location
}

if (-not (Test-Path $tgz) -or ((Get-Item $tgz).Length -lt 1024)) {
    throw "Archive missing or too small: $tgz"
}

Write-Host "==> Uploading to $SshTarget ..."
& scp $tgz "${SshTarget}:/tmp/waynoh-backend-sync.tgz"
Remove-Item $tgz -Force -ErrorAction SilentlyContinue

$rootUnix = (($RemoteAppRoot.TrimEnd('\', '/')) -replace '\\', '/') -replace "`r", ''
$rootUnix = $rootUnix.Trim()

# Build remote bash with LF-only lines (avoid CRLF from .ps1 breaking bash on Linux).
$remoteLines = @(
    'set -euo pipefail'
    "cd $rootUnix"
    'if [ ! -f docker-compose.yml ]; then echo "docker-compose.yml not found"; pwd; exit 1; fi'
    'if [ ! -d backend ]; then mkdir -p backend; fi'
    'cp backend/.env /tmp/.waynoh.env.bak 2>/dev/null || true'
    'cp backend/service-account.json /tmp/.waynoh.sa.bak 2>/dev/null || true'
    'cp backend/firebase-credentials.json /tmp/.waynoh.fb.bak 2>/dev/null || true'
    'tar -xzf /tmp/waynoh-backend-sync.tgz -C backend'
    'mv /tmp/.waynoh.env.bak backend/.env 2>/dev/null || true'
    'mv /tmp/.waynoh.sa.bak backend/service-account.json 2>/dev/null || true'
    'mv /tmp/.waynoh.fb.bak backend/firebase-credentials.json 2>/dev/null || true'
    'rm -f /tmp/waynoh-backend-sync.tgz'
    'echo "==> Verify DELETE route in chats.py:"'
    'grep -n ''@router.delete'' backend/routers/chats.py || { echo "ERROR: @router.delete not found in chats.py"; exit 1; }'
    'echo "==> docker-compose build --no-cache api ..."'
    'docker-compose build --no-cache api'
    'docker-compose up -d api'
    # Health via exec: host :8000 is empty if the api container is down or ports are not published.
    'sleep 3'
    'docker-compose exec -T api curl -sS --max-time 25 -o /dev/null -f http://127.0.0.1:8000/health && echo "health: ok" || { echo "WARN: api not healthy inside container. Run: docker-compose ps -a; docker-compose logs --tail=100 api"; true; }'
)
$remote = [string]::Join("`n", $remoteLines)
$remote = $remote -replace "`r`n", "`n" -replace "`r", "`n"

Write-Host "==> Running remote commands via ssh ..."
$tmpSh = Join-Path $env:TEMP ("waynoh-remote-{0}.sh" -f [Guid]::NewGuid().ToString("n").Substring(0, 8))
try {
    # UTF-8 no BOM, LF-only newlines (bash on Linux rejects CRLF from Windows pipes).
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($tmpSh, $remote + "`n", $utf8)
    # cmd.exe handles stdin redirect to ssh reliably on Windows PowerShell 5.1
    $cmdLine = 'ssh ' + $SshTarget + ' bash -s < "' + ($tmpSh -replace '/', '\\') + '"'
    $p = Start-Process -FilePath "cmd.exe" -ArgumentList "/c", $cmdLine -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -ne 0) {
        throw "Remote ssh failed with exit code $($p.ExitCode)"
    }
} finally {
    Remove-Item -LiteralPath $tmpSh -Force -ErrorAction SilentlyContinue
}

Write-Host "==> Done."

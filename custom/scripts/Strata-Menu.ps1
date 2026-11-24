# Strata launcher menu: start the installed model on this PC only, start it for other devices (Tailscale) with an
# API key, or run setup from the start.
# Run it with:  powershell -NoProfile -ExecutionPolicy Bypass -File .\custom\scripts\Strata-Menu.ps1
#
# The API key is kept outside the Strata folder (so it never ends up in git): %APPDATA%\Strata\api-key.txt
# It is created on the first public start; delete the file to get a new key on the next one.

# This file is in custom\scripts: the Strata folder is two levels up.
$strataRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$startHere = Join-Path $strataRoot "START-HERE.bat"
$keyFile = Join-Path $env:APPDATA "Strata\api-key.txt"
$port = 8080

if (-not (Test-Path $startHere)) {
    Write-Host "START-HERE.bat was not found in $strataRoot" -ForegroundColor Red
    Read-Host "Press Enter to close"
    exit 1
}

function Get-StrataApiKey {
    if (Test-Path $keyFile) {
        $key = (Get-Content $keyFile -Raw).Trim()
        if ($key) { return $key }
    }
    # 32 random bytes from the system's cryptographic generator, as 64 hex characters
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $rng.Dispose()
    $key = -join ($bytes | ForEach-Object { $_.ToString("x2") })
    New-Item -ItemType Directory -Force (Split-Path $keyFile) | Out-Null
    Set-Content -Path $keyFile -Value $key -Encoding ascii -NoNewline
    Write-Host "  A new API key was created and saved in $keyFile" -ForegroundColor Green
    return $key
}

function Show-PublicInfo([string]$key) {
    $ts = $null
    if (Get-Command tailscale -ErrorAction SilentlyContinue) {
        $ts = (& tailscale ip -4 2>$null | Select-Object -First 1)
    }
    Write-Host ""
    Write-Host "  Public mode: other devices can reach Strata, with this API key:" -ForegroundColor Cyan
    Write-Host "    $key" -ForegroundColor White
    try { Set-Clipboard -Value $key; Write-Host "  (copied to the clipboard)" } catch {}
    if ($ts) {
        Write-Host "  From your Tailscale devices:"
        Write-Host "    web app:  http://${ts}:$port/"
        Write-Host "    API base: http://${ts}:$port/v1   (Authorization: Bearer <key>)"
    } else {
        Write-Host "  Tailscale was not found on this PC: use this PC's network address, port $port." -ForegroundColor Yellow
    }
    $rule = $null
    try { $rule = Get-NetFirewallRule -DisplayName "Strata $port (Tailscale)" -ErrorAction Stop } catch {}
    if (-not $rule) {
        Write-Host ""
        Write-Host "  The Windows firewall may block other devices. Run this once in an admin PowerShell:" -ForegroundColor Yellow
        Write-Host "    New-NetFirewallRule -DisplayName `"Strata $port (Tailscale)`" -Direction Inbound -Protocol TCP -LocalPort $port -RemoteAddress 100.64.0.0/10 -Action Allow"
    }
    Write-Host ""
}

while ($true) {
    Clear-Host
    Write-Host ""
    Write-Host "  Strata" -ForegroundColor Cyan
    Write-Host "  ======"
    Write-Host ""
    Write-Host "  1) Start Strata on this PC only (START-HERE.bat --yes --host 127.0.0.1)"
    Write-Host "  2) Start Strata in public mode: other devices / Tailscale, with an API key"
    Write-Host "  3) Run setup from the start and answer every question (START-HERE.bat --setup)"
    Write-Host "  K) Show the API key and how to connect (does not start anything)"
    Write-Host "  Q) Quit"
    Write-Host ""
    $choice = (Read-Host "  Your choice [1]").Trim()
    if ($choice -eq "") { $choice = "1" }

    # setup saves --host and --api-key in the model's config, so the local start sets the host back to 127.0.0.1
    $arguments = $null
    switch ($choice.ToUpper()) {
        "1" { $arguments = "--yes --host 127.0.0.1" }
        "2" {
            $key = Get-StrataApiKey
            Show-PublicInfo $key
            Read-Host "  Note the key, then press Enter to start Strata" | Out-Null
            $arguments = "--yes --host 0.0.0.0 --api-key $key"
        }
        "3" { $arguments = "--setup" }
        "K" {
            Show-PublicInfo (Get-StrataApiKey)
            Read-Host "  Press Enter to go back to the menu" | Out-Null
        }
        "Q" { exit 0 }
    }
    if ($choice.ToUpper() -eq "K") { continue }
    if (-not $arguments) {
        Write-Host "  Please type 1, 2, 3, K or Q." -ForegroundColor Yellow
        Start-Sleep -Seconds 2
        continue
    }

    Write-Host ""
    Write-Host "  Running START-HERE.bat $($arguments -replace '--api-key \S+', '--api-key ***') ..." -ForegroundColor Green
    Write-Host ""
    & cmd.exe /c "`"$startHere`" $arguments"
    exit $LASTEXITCODE
}

[CmdletBinding()]
param(
    [switch]$InstallAgy,
    [switch]$SkipCleanupBackgroundProcess,
    [string]$DownloadDir = (Join-Path $env:TEMP 'codexbar-windows-setup')
)

$ErrorActionPreference = 'Stop'

function Write-Info([string]$Message) {
    Write-Host "[INFO] $Message" -ForegroundColor Cyan
}

function Write-Ok([string]$Message) {
    Write-Host "[OK]   $Message" -ForegroundColor Green
}

function Write-Warn([string]$Message) {
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

if (-not ($env:OS -eq 'Windows_NT')) {
    throw 'This script only supports Windows. On macOS/Linux, please use steipete/CodexBar.'
}

New-Item -ItemType Directory -Force -Path $DownloadDir | Out-Null

# 1. Query latest release from nesszer/Win-CodexBar
Write-Info 'Fetching latest release metadata from nesszer/Win-CodexBar...'
$release = Invoke-RestMethod `
    -Uri 'https://api.github.com/repos/nesszer/Win-CodexBar/releases/latest' `
    -Headers @{ 'User-Agent' = 'codexbar-windows-setup' }

$tag = $release.tag_name
Write-Ok "Latest release: $tag"

$setupAsset = $release.assets | Where-Object { $_.name -match '(?i)^CodexBar-.*-Setup\.exe$' } | Select-Object -First 1
if (-not $setupAsset) {
    $setupAsset = $release.assets | Where-Object { $_.name -match '(?i)setup\.exe$' } | Select-Object -First 1
}
if (-not $setupAsset) {
    throw "No Setup.exe asset found in release $tag."
}

$shaAsset = $release.assets | Where-Object { $_.name -eq "$($setupAsset.name).sha256" } | Select-Object -First 1

$setupPath = Join-Path $DownloadDir $setupAsset.name
Write-Info "Downloading $($setupAsset.name) ($($setupAsset.size) bytes)..."
Invoke-WebRequest -Uri $setupAsset.browser_download_url -OutFile $setupPath -UseBasicParsing

$actualSize = (Get-Item $setupPath).Length
if ($setupAsset.size -and ($actualSize -ne $setupAsset.size)) {
    throw "Downloaded file size mismatch: expected $($setupAsset.size), got $actualSize."
}

# 2. Verify SHA-256 checksum if provided
$actualHash = (Get-FileHash -Path $setupPath -Algorithm SHA256).Hash.ToUpperInvariant()
if ($shaAsset) {
    $shaPath = Join-Path $DownloadDir $shaAsset.name
    Invoke-WebRequest -Uri $shaAsset.browser_download_url -OutFile $shaPath -UseBasicParsing
    $shaContent = (Get-Content -Path $shaPath -Raw).Trim()
    $expectedHash = ($shaContent -split '\s+')[0].ToUpperInvariant()
    if ($actualHash -ne $expectedHash) {
        throw "SHA-256 mismatch! Expected: $expectedHash, Actual: $actualHash"
    }
    Write-Ok "SHA-256 verified: $actualHash"
} else {
    Write-Warn "No matching .sha256 file found for $($setupAsset.name); computed SHA-256: $actualHash"
}

# 3. Stop any existing codexbar process before upgrade/install
$existing = Get-Process -Name 'codexbar' -ErrorAction SilentlyContinue
if ($existing) {
    Write-Info 'Stopping existing codexbar process before installation...'
    Stop-Process -Name 'codexbar' -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
}

# 4. Run Inno Setup silently
Write-Info "Installing Win-CodexBar $tag silently..."
$installer = Start-Process `
    -FilePath $setupPath `
    -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-' `
    -PassThru

# Wait for installer process itself (with timeout protection in case Inno [Run] spawns codexbar.exe)
$deadline = (Get-Date).AddMinutes(3)
while (-not $installer.HasExited -and (Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 2
}

$installedExe = Join-Path $env:LOCALAPPDATA 'Programs\CodexBar\codexbar.exe'
if (-not (Test-Path $installedExe)) {
    throw "Installation finished but executable was not found at $installedExe."
}
Write-Ok "Installed at: $installedExe"

# 5. Clean up background codexbar process launched inside isolated desktop session
if (-not $SkipCleanupBackgroundProcess) {
    Start-Sleep -Seconds 2
    $spawned = Get-Process -Name 'codexbar' -ErrorAction SilentlyContinue
    if ($spawned) {
        Write-Info 'Stopping background codexbar process to release single-instance lock for interactive desktop launch...'
        Stop-Process -Name 'codexbar' -Force -ErrorAction SilentlyContinue
    }
}

# 6. Optional: Install and verify Antigravity CLI (agy)
if ($InstallAgy) {
    $agyExe = Join-Path $env:LOCALAPPDATA 'agy\bin\agy.exe'
    if (-not (Test-Path $agyExe)) {
        Write-Info 'Installing official Antigravity CLI (agy)...'
        Invoke-RestMethod 'https://antigravity.google/cli/install.ps1' | Invoke-Expression
    }

    if (Test-Path $agyExe) {
        $agyVer = (& $agyExe --version 2>$null | Select-Object -First 1)
        Write-Ok "Antigravity CLI ready: $agyExe ($agyVer)"

        Write-Info 'Testing Antigravity CLI live usage report...'
        try {
            $usageRaw = & $agyExe -p '/usage' --output-format json --print-timeout 25s 2>$null
            $usageJson = $usageRaw | ConvertFrom-Json -ErrorAction Stop
            if ($usageJson.status -eq 'SUCCESS') {
                Write-Ok 'Antigravity CLI live quota probe succeeded.'
            } else {
                Write-Warn "Antigravity CLI returned status '$($usageJson.status)'. Run agy interactively once to sign in."
            }
        } catch {
            Write-Warn 'Antigravity CLI needs one-time interactive Google sign-in. Open a terminal and run: & "$env:LOCALAPPDATA\agy\bin\agy.exe"'
        }
    } else {
        Write-Warn "agy.exe was not found at $agyExe after installer finished."
    }
}

# 7. Summary of local provider prerequisites (existence check only, no secrets read)
Write-Host ''
Write-Host '=== Environment Summary ===' -ForegroundColor White
Write-Host ("Win-CodexBar : $installedExe (Present: $(Test-Path $installedExe))")
Write-Host ("Codex Auth   : $(Join-Path $env:USERPROFILE '.codex\auth.json') (Present: $(Test-Path (Join-Path $env:USERPROFILE '.codex\auth.json')))")
Write-Host ("Antigravity  : $(Join-Path $env:LOCALAPPDATA 'agy\bin\agy.exe') (Present: $(Test-Path (Join-Path $env:LOCALAPPDATA 'agy\bin\agy.exe')))")
Write-Host ("Gemini OAuth : $(Join-Path $env:USERPROFILE '.gemini\oauth_creds.json') (Present: $(Test-Path (Join-Path $env:USERPROFILE '.gemini\oauth_creds.json')))")
Write-Host ''
Write-Ok 'Setup complete! Please launch CodexBar manually from the Windows Start Menu so its tray icon attaches to your interactive taskbar.'

# Lab 11 - Part 3: build, inspect, install and run the DEB package inside WSL (Ubuntu).
# Run from PowerShell:  powershell -ExecutionPolicy Bypass -File .\scripts\2_linux_deb.ps1
# The install step runs "sudo dpkg -i", so WSL may ask for your Linux password.

param([string]$Distro = 'Ubuntu', [string]$Email = '')

. (Join-Path $PSScriptRoot 'common.ps1')
Start-Transcript -Path (Join-Path $LogDir 'deb_transcript.txt') -Force | Out-Null
Set-Location $Repo
$wslArgs = @()
if ($Distro) { $wslArgs += @('-d', $Distro) }

# Maintainer e-mail: taken from your existing Git configuration (never invented).
if (-not $Email) { $Email = (git config --global user.email) }
if (-not $Email) { throw 'No e-mail found in Git config. Re-run with -Email <your-git-email>' }
$Email = $Email.Trim()

function Wsl-Step([string]$step, [string]$title, [string]$shot) {
    Title $title
    & wsl @wslArgs --cd "$Repo" -- bash linux/build_deb.sh $step $Email
    if ($LASTEXITCODE -ne 0) { throw "WSL step '$step' failed ($LASTEXITCODE)" }
    Save-Shot $shot
}

Title 'Part 3: check Linux build tools (installs gcc / dpkg-dev / file only if missing)'
& wsl @wslArgs --cd "$Repo" -- bash linux/build_deb.sh deps
if ($LASTEXITCODE -ne 0) { throw 'Linux build tools are missing and could not be installed.' }

Wsl-Step 'build'   'Part 3: compile with gcc and build the DEB (dpkg-deb --build)' '06_deb_build_command.png'
Wsl-Step 'inspect' 'Part 3: DEB metadata verification (dpkg-deb --info / --contents)' '07_deb_metadata_verification.png'
Wsl-Step 'install' 'Part 3: install the DEB and verify with dpkg' '08_deb_install_dpkg_verification.png'
Wsl-Step 'run'     'Part 3: run the INSTALLED Linux application' '09_deb_run_installed_app.png'
"deb steps finished OK $(Get-Date)" | Out-File (Join-Path $LogDir 'deb_steps.txt') -Encoding utf8
Write-Host "`nPart 3 (DEB) complete." -ForegroundColor Green

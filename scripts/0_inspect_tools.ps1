# Lab 11 - Step 0: inspect the tools already on this computer.
# This script only READS information. It installs nothing and changes nothing.
# Output: ..\logs\inspect.txt

$ErrorActionPreference = 'Continue'
$env:WSL_UTF8 = '1'
$Repo = Split-Path -Parent $PSScriptRoot
$LogDir = Join-Path $Repo 'logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$Log = Join-Path $LogDir 'inspect.txt'
"Lab 11 tool inspection - $(Get-Date)" | Out-File $Log -Encoding utf8

function Section($title, [scriptblock]$block) {
    "`n===== $title =====" | Tee-Object -FilePath $Log -Append
    try { & $block 2>&1 | Out-String -Width 200 | Tee-Object -FilePath $Log -Append }
    catch { "ERROR: $_" | Tee-Object -FilePath $Log -Append }
}
function Has($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

Section 'Windows / PowerShell' { [Environment]::OSVersion.VersionString; "PowerShell $($PSVersionTable.PSVersion)"; "Arch: $env:PROCESSOR_ARCHITECTURE" }
Section '.NET Framework C# compiler (csc.exe)' {
    Get-ChildItem "$env:WINDIR\Microsoft.NET\Framework64\v4*\csc.exe" -ErrorAction SilentlyContinue | ForEach-Object FullName
}
Section 'dotnet SDKs' { if (Has dotnet) { dotnet --list-sdks } else { 'dotnet: not found' } }
Section 'WiX Toolset' {
    if (Has wix) { "wix: $((Get-Command wix).Source)"; wix --version } else { 'wix (v4+): not found' }
    if (Has candle) { "candle (WiX v3): $((Get-Command candle).Source)" } else { 'candle (WiX v3): not found' }
    Get-ChildItem "${env:ProgramFiles(x86)}\WiX Toolset*" -Directory -ErrorAction SilentlyContinue | ForEach-Object FullName
    if (Has dotnet) { dotnet tool list --global }
}
Section 'C/C++ compilers on Windows' {
    foreach ($c in 'g++','gcc','cl') { if (Has $c) { "$c -> $((Get-Command $c).Source)" } else { "${c}: not found" } }
}
Section 'Git (Windows)' {
    if (Has git) {
        git --version
        "user.name  = $(git config --global user.name)"
        "user.email = $(git config --global user.email)"
        "core.autocrlf = $(git config --global core.autocrlf)"
    } else { 'git: not found' }
}
Section 'GitHub CLI' {
    if (Has gh) {
        gh --version
        gh auth status
        'Does the Lab 11 repo already exist?'
        gh repo view sahyounilynn-netizen/lab11-configurations-lynn-sahyouni --json url 2>&1
    } else { 'gh: not found' }
}
Section 'WSL distributions' { if (Has wsl) { wsl -l -v } else { 'wsl: not found' } }
Section 'Default WSL distro: OS, compiler, packaging tools, git identity' {
    if (Has wsl) {
        wsl -- bash -lc 'grep PRETTY_NAME /etc/os-release; echo "user=$(whoami) uname -m=$(uname -m) dpkg-arch=$(dpkg --print-architecture 2>/dev/null)"; gcc --version 2>&1 | head -1 || echo "gcc: not found"; dpkg-deb --version 2>&1 | head -1; command -v file >/dev/null && echo "file: present" || echo "file: not found"; echo "wsl git user.name=$(git config --global user.name 2>/dev/null)"; echo "wsl git user.email=$(git config --global user.email 2>/dev/null)"; sudo -n true 2>/dev/null && echo "sudo: passwordless" || echo "sudo: needs password"'
    }
}
"`nDone. Results saved to $Log" | Tee-Object -FilePath $Log -Append

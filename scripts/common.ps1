# Shared helpers for the Lab 11 scripts (dot-sourced by the other scripts).
# Save-Shot captures a real screenshot of the current screen (or the window in front)
# into the screenshots folder so the proof images are genuine captures of this run.

$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'
$Repo     = Split-Path -Parent $PSScriptRoot
$ShotDir  = Join-Path $Repo 'screenshots'
$LogDir   = Join-Path $Repo 'logs'
$PkgDir   = Join-Path $Repo 'packages'
New-Item -ItemType Directory -Force -Path $ShotDir, $LogDir, $PkgDir | Out-Null

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
if (-not ('Lab11.Win' -as [type])) {
    Add-Type -Namespace Lab11 -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
public struct RECT { public int Left, Top, Right, Bottom; }
'@
}
[Lab11.Win]::SetProcessDPIAware() | Out-Null

function Save-Shot {
    param([Parameter(Mandatory)][string]$Name, [switch]$FullScreen, [int]$DelaySeconds = 1)
    Start-Sleep -Seconds $DelaySeconds
    if ($FullScreen) {
        $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $x = $b.X; $y = $b.Y; $w = $b.Width; $h = $b.Height
    } else {
        $r = New-Object Lab11.Win+RECT
        [Lab11.Win]::GetWindowRect([Lab11.Win]::GetForegroundWindow(), [ref]$r) | Out-Null
        $x = [Math]::Max($r.Left, 0); $y = [Math]::Max($r.Top, 0)
        $w = $r.Right - $x; $h = $r.Bottom - $y
        if ($w -lt 200 -or $h -lt 150) {
            $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
            $x = $b.X; $y = $b.Y; $w = $b.Width; $h = $b.Height
        }
    }
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($x, $y, 0, 0, $bmp.Size)
    $path = Join-Path $ShotDir $Name
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "  [screenshot saved: screenshots\$Name]" -ForegroundColor DarkGray
}

function Show-Cmd([string]$text) { Write-Host "PS> $text" -ForegroundColor Yellow }
function Title([string]$text) {
    Clear-Host
    Write-Host "Lab 11 - Lynn Sahyouni - $text" -ForegroundColor Cyan
    Write-Host ('=' * 70) -ForegroundColor Cyan
}
function Pause-ForUser([string]$msg) { Write-Host "`n$msg" -ForegroundColor Green; [void](Read-Host 'Press Enter to continue') }

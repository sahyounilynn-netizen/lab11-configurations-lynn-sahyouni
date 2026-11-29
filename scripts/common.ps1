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
if (-not ('Lab11.Win3' -as [type])) {
    Add-Type -Namespace Lab11 -Name Win3 -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
[DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int ht, bool repaint);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
public struct RECT { public int Left, Top, Right, Bottom; }
'@
}
[Lab11.Win3]::SetProcessDPIAware() | Out-Null
# The PowerShell window this script was started from (it is in front when you press Enter).
# Screenshots of terminal output are taken of THIS window, even if you switch to another one.
if (-not $global:Lab11TermWindow -or $global:Lab11TermWindow -eq [IntPtr]::Zero) {
    $global:Lab11TermWindow = [Lab11.Win3]::GetForegroundWindow()
}

function Save-Shot {
    param([Parameter(Mandatory)][string]$Name, [switch]$FullScreen, [int]$DelaySeconds = 1, [IntPtr]$Window = [IntPtr]::Zero)
    Start-Sleep -Seconds $DelaySeconds
    $path = Join-Path $ShotDir $Name
    if ($FullScreen) {
        $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($b.X, $b.Y, 0, 0, $bmp.Size)
        $g.Dispose()
    } else {
        $h = if ($Window -ne [IntPtr]::Zero) { $Window } else { $global:Lab11TermWindow }
        if ([Lab11.Win3]::IsIconic($h)) { [Lab11.Win3]::ShowWindow($h, 9) | Out-Null }
        [Lab11.Win3]::SetForegroundWindow($h) | Out-Null
        Start-Sleep -Milliseconds 700
        $r = New-Object Lab11.Win3+RECT
        [Lab11.Win3]::GetWindowRect($h, [ref]$r) | Out-Null
        $w = $r.Right - $r.Left; $ht = $r.Bottom - $r.Top
        $bmp = New-Object System.Drawing.Bitmap $w, $ht
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        if ([Lab11.Win3]::GetForegroundWindow() -eq $h) {
            # window is in front: copy it from the screen
            $g.CopyFromScreen([Math]::Max($r.Left, 0), [Math]::Max($r.Top, 0), [Math]::Max(-$r.Left, 0), [Math]::Max(-$r.Top, 0), $bmp.Size)
        } else {
            # another window is in front: ask Windows to render this window directly
            $hdc = $g.GetHdc()
            [Lab11.Win3]::PrintWindow($h, $hdc, 2) | Out-Null   # 2 = PW_RENDERFULLCONTENT
            $g.ReleaseHdc($hdc)
        }
        $g.Dispose()
    }
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "  [screenshot saved: screenshots\$Name]" -ForegroundColor DarkGray
}

function Show-Cmd([string]$text) { Write-Host "PS> $text" -ForegroundColor Yellow }
function Title([string]$text) {
    Clear-Host
    Write-Host "Lab 11 - Lynn Sahyouni - $text" -ForegroundColor Cyan
    Write-Host ('=' * 70) -ForegroundColor Cyan
}
function Pause-ForUser([string]$msg) { Write-Host "`n$msg" -ForegroundColor Green; [void](Read-Host 'Press Enter to continue') }

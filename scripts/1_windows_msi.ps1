# Lab 11 - Part 2: build, inspect, install and run the Windows MSI package.
# Run from PowerShell:  powershell -ExecutionPolicy Bypass -File .\scripts\1_windows_msi.ps1
# Installing the MSI shows a Windows UAC prompt - click Yes.

param([switch]$InstallWix)   # only installs WiX 5 (dotnet global tool) when this switch is given

. (Join-Path $PSScriptRoot 'common.ps1')
Start-Transcript -Path (Join-Path $LogDir 'msi_transcript.txt') -Force | Out-Null
Set-Location $Repo
$BuildDir = Join-Path $Repo 'windows\build'
$Exe      = Join-Path $BuildDir 'HelloWorld_Lynn_Sahyouni.exe'
$Msi      = Join-Path $PkgDir 'helloworld_Lynn_Sahyouni.msi'
$Wxs      = 'windows\installer\Product.wxs'
New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

# ---------- 1. Compile the C# application ----------
$csc = Get-ChildItem "$env:WINDIR\Microsoft.NET\Framework64\v4*\csc.exe" | Select-Object -Last 1 -ExpandProperty FullName
if (-not $csc) { throw 'csc.exe (.NET Framework 4.x C# compiler) was not found.' }
Title 'Step 1: compile the Windows application'
Show-Cmd "csc.exe /nologo /target:exe /platform:x64 /out:windows\build\HelloWorld_Lynn_Sahyouni.exe windows\src\HelloWorld.cs"
& $csc /nologo /target:exe /platform:x64 "/out:$Exe" 'windows\src\HelloWorld.cs'
if ($LASTEXITCODE -ne 0) { throw "C# compilation failed ($LASTEXITCODE)" }
Show-Cmd '.\windows\build\HelloWorld_Lynn_Sahyouni.exe'
& $Exe
"compiled: $Exe" | Out-File (Join-Path $LogDir 'msi_steps.txt') -Encoding utf8

# ---------- 2. Make sure WiX is available ----------
$dotnetTools = Join-Path $env:USERPROFILE '.dotnet\tools'
if ((Test-Path $dotnetTools) -and ($env:Path -notlike "*$dotnetTools*")) { $env:Path += ";$dotnetTools" }
if (-not (Get-Command wix -ErrorAction SilentlyContinue)) {
    if ($InstallWix) {
        if (-not (dotnet --list-sdks)) {
            Write-Host 'No .NET SDK found - installing the .NET 8 SDK with winget (needed to install WiX)...' -ForegroundColor Yellow
            winget install --id Microsoft.DotNet.SDK.8 --exact --source winget
            if ($LASTEXITCODE -ne 0 -and -not (dotnet --list-sdks)) { throw '.NET SDK install failed.' }
        }
        Write-Host 'Installing WiX Toolset 5.0.2 as a .NET global tool...' -ForegroundColor Yellow
        dotnet tool install --global wix --version 5.0.2
        if ($LASTEXITCODE -ne 0) { throw 'WiX install failed.' }
        $env:Path += ";$dotnetTools"
    } else { throw 'WiX (wix.exe) not found. Re-run with -InstallWix to install WiX 5.0.2.' }
}

# ---------- 3. Build the MSI with WiX ----------
Title 'Step 2: build the MSI with the WiX Toolset'
Show-Cmd 'wix --version'
wix --version
Show-Cmd "wix build $Wxs -arch x64 -d BinDir=windows\build -d DocDir=docs -d RootDir=. -o packages\helloworld_Lynn_Sahyouni.msi"
wix build $Wxs -arch x64 -d BinDir=windows\build -d DocDir=docs -d RootDir=. -o $Msi
if ($LASTEXITCODE -ne 0) { throw "wix build failed ($LASTEXITCODE)" }
Write-Host "`nBuild succeeded:" -ForegroundColor Green
Get-Item $Msi | Format-Table Name, Length, LastWriteTime -AutoSize | Out-Host
Remove-Item (Join-Path $PkgDir 'helloworld_Lynn_Sahyouni.wixpdb') -ErrorAction SilentlyContinue
Save-Shot '01_msi_build_wix.png'

# ---------- 4. Show the MSI package properties (metadata) ----------
Title 'Step 3: MSI package properties (read from the .msi database)'
$installer = New-Object -ComObject WindowsInstaller.Installer
$db = $installer.OpenDatabase([string]$Msi, [int]0)
function Show-Table([string]$sql, [int]$cols, [string]$fmt) {
    $view = $db.OpenView($sql)
    $view.Execute()
    $n = 0
    while ($true) {
        $rec = $view.Fetch()
        if ($null -eq $rec) { break }
        $vals = New-Object string[] $cols
        for ($i = 1; $i -le $cols; $i++) { $vals[$i - 1] = [string]$rec.StringData($i) }
        Write-Host ($fmt -f [object[]]$vals)
        $n++
    }
    $view.Close()
    if ($n -eq 0) { Write-Host '  (no rows)' }
}
$si = $installer.SummaryInformation([string]$Msi, [int]0)
$sp = { param($i) $si.Property($i) }
Write-Host 'Summary information:' -ForegroundColor Cyan
"  Title    : $(& $sp 2)`n  Subject  : $(& $sp 3)`n  Author   : $(& $sp 4)`n  Keywords : $(& $sp 5)`n  Platform : $(& $sp 7)" | Out-Host
Write-Host 'Property table:' -ForegroundColor Cyan
Show-Table "SELECT Property, Value FROM Property WHERE Property='ProductName' OR Property='Manufacturer' OR Property='ProductVersion' OR Property='ProductCode' OR Property='UpgradeCode' OR Property='ARPCONTACT'" 2 '  {0,-15}: {1}'
Write-Host 'Features:' -ForegroundColor Cyan
Show-Table 'SELECT Feature, Title FROM Feature' 2 '  {0,-20} {1}'
Write-Host 'Directories:' -ForegroundColor Cyan
Show-Table 'SELECT Directory, Directory_Parent, DefaultDir FROM Directory' 3 '  {0,-20} parent={1,-20} name={2}'
Write-Host 'Components -> files:' -ForegroundColor Cyan
Show-Table 'SELECT Component_, FileName FROM File' 2 '  {0,-15} {1}'
$db = $null; $si = $null; [GC]::Collect(); [GC]::WaitForPendingFinalizers()
Save-Shot '02_msi_package_properties.png'

# ---------- 5. Install the MSI ----------
# Remove an earlier install of this lab package first (same version, new build), so the
# rebuilt MSI is a clean install and Installed apps shows a single entry.
$old = Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
    Where-Object DisplayName -eq 'HelloWorld Lynn Sahyouni'
foreach ($o in @($old)) {
    if (-not $o) { continue }
    Write-Host "Removing previous install $($o.PSChildName) (approve the UAC prompt)..." -ForegroundColor Yellow
    $u = Start-Process msiexec.exe -ArgumentList '/x', $o.PSChildName, '/qb' -Wait -PassThru
    Write-Host "  uninstall exit code: $($u.ExitCode)"
    if ($u.ExitCode -ne 0) { throw "Could not remove the previous install ($($u.ExitCode))." }
}
Title 'Step 4: install the MSI (approve the UAC prompt)'
$installLog = Join-Path $LogDir 'msi_install.log'
Show-Cmd "msiexec /i packages\helloworld_Lynn_Sahyouni.msi /qb /l*v logs\msi_install.log"
$p = Start-Process msiexec.exe -ArgumentList '/i', "`"$Msi`"", '/qb', '/l*v', "`"$installLog`"" -Wait -PassThru
Write-Host "msiexec exit code: $($p.ExitCode)  (0 = success)"
if ($p.ExitCode -ne 0) { throw "MSI install failed ($($p.ExitCode)). See logs\msi_install.log" }
Get-Content $installLog | Select-String 'Installation (completed|success)' | Select-Object -Last 2 | ForEach-Object { $_.Line.Trim() } | Out-Host
Write-Host "`nUninstall registry entry:" -ForegroundColor Cyan
Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
    Where-Object DisplayName -eq 'HelloWorld Lynn Sahyouni' |
    Format-List DisplayName, DisplayVersion, Publisher, Contact, InstallDate, PSChildName | Out-Host
Write-Host 'Installed files:' -ForegroundColor Cyan
Get-ChildItem 'C:\Program Files\Lynn Sahyouni\HelloWorld' -Recurse -File | ForEach-Object FullName | Out-Host
Save-Shot '03_msi_installation.png'

# ---------- 6. Installed Apps entry ----------
# Opens Settings > Apps > Installed apps, makes the window narrow (the left menu with the
# account name collapses), waits for the search, then captures only the Settings window.
$flag = Join-Path $LogDir 'capture_installed_apps.flag'
Remove-Item $flag -ErrorAction SilentlyContinue
Start-Process 'ms-settings:appsfeatures'
Start-Sleep -Seconds 4
$settings = [Lab11.Win3]::GetForegroundWindow()
[Lab11.Win3]::ShowWindow($settings, 9) | Out-Null          # restore if maximized
[Lab11.Win3]::MoveWindow($settings, 80, 60, 1000, 900, $true) | Out-Null
Write-Host "`nSettings > Apps > Installed apps is open." -ForegroundColor Green
Write-Host 'In its "Search apps" box type:  HelloWorld Lynn Sahyouni' -ForegroundColor Green
Write-Host 'Then click back on this PowerShell window and press Enter (waits up to 5 minutes).' -ForegroundColor Green
$deadline = (Get-Date).AddMinutes(5)
while ((Get-Date) -lt $deadline -and -not (Test-Path $flag)) {
    if ([Console]::KeyAvailable) { [void][Console]::ReadKey($true); break }
    Start-Sleep -Milliseconds 300
}
Remove-Item $flag -ErrorAction SilentlyContinue
[Lab11.Win3]::SetForegroundWindow($settings) | Out-Null
Save-Shot '04_msi_installed_apps_entry.png' -Window $settings -DelaySeconds 2
Pause-ForUser 'Screenshot taken. Click back on this PowerShell window.'

# ---------- 7. Run the installed program ----------
Title 'Step 5: run the INSTALLED Windows application'
$installedExe = 'C:\Program Files\Lynn Sahyouni\HelloWorld\HelloWorld_Lynn_Sahyouni.exe'
Show-Cmd "& '$installedExe'"
& $installedExe
Write-Host "exit code: $LASTEXITCODE"
Write-Host "`nStart Menu shortcuts:" -ForegroundColor Cyan
Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\HelloWorld Lynn Sahyouni" | ForEach-Object Name | Out-Host
Save-Shot '05_msi_run_installed_app.png'
"msi steps finished OK $(Get-Date)" | Out-File (Join-Path $LogDir 'msi_steps.txt') -Append -Encoding utf8
Write-Host "`nPart 2 (MSI) complete." -ForegroundColor Green

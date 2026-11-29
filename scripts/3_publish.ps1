# Lab 11 - create source.zip, commit with your existing Git identity, push to the NEW
# (empty) GitHub repository, verify, and write
# ..\github_repo_link.txt (the file you upload). The empty GitHub repository must exist first.
# Run from PowerShell:  powershell -ExecutionPolicy Bypass -File .\scripts\3_publish.ps1

param([string]$Message = 'Lab 11: HelloWorld MSI and DEB packages (Lynn Sahyouni)')

. (Join-Path $PSScriptRoot 'common.ps1')
Start-Transcript -Path (Join-Path $LogDir 'publish_transcript.txt') -Force | Out-Null
$ErrorActionPreference = 'Continue'
Set-Location $Repo
$Owner = 'sahyounilynn-netizen'
$Name  = 'lab11-configurations-lynn-sahyouni'
$Log   = Join-Path $LogDir 'publish.txt'
"publish run $(Get-Date)" | Out-File $Log -Encoding utf8
function Note($t) { $t | Tee-Object -FilePath $Log -Append | Out-Host }
function Fail($t) { Note "ERROR: $t"; exit 1 }

# ---------- 1. Check deliverables exist ----------
$required = 'README.md', 'docs\help.txt', 'docs\user_guide.txt', 'windows\src\HelloWorld.cs',
            'windows\installer\Product.wxs', 'linux\src\helloworld.c', 'linux\build_deb.sh',
            'linux\debian\control', 'packages\helloworld_Lynn_Sahyouni.msi', 'packages\helloworld_Lynn_Sahyouni.deb'
foreach ($f in $required) { if (-not (Test-Path $f)) { Fail "missing $f" } }
$shots = Get-ChildItem screenshots\*.png
Note "screenshots: $($shots.Count)"; $shots | ForEach-Object { Note "  $($_.Name)" }

# ---------- 2. source.zip (source + build/configuration files, forward-slash paths) ----------
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zipPath = Join-Path $Repo 'source.zip'
Remove-Item $zipPath -ErrorAction SilentlyContinue
$include = @('README.md', '.gitignore', '.gitattributes') +
           (Get-ChildItem docs, windows\src, windows\installer, linux\src, linux\debian, scripts -File -Recurse | ForEach-Object { $_.FullName.Substring($Repo.Length + 1) }) +
           @('linux\build_deb.sh')
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
foreach ($rel in ($include | Sort-Object -Unique)) {
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $Repo $rel), ($rel -replace '\\', '/')) | Out-Null
}
$zip.Dispose()
Note "`nsource.zip contents:"
$z = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
$z.Entries | ForEach-Object { Note ('  {0,8}  {1}' -f $_.Length, $_.FullName) }
$z.Dispose()

# ---------- 3. Git identity and commit ----------
$gn = git config user.name; $ge = git config user.email
Note "`ngit identity: $gn <$ge>"
if (-not $gn -or -not $ge) { Fail 'Git user.name / user.email is not set.' }
if (-not (Test-Path .git)) { git init -b main | Out-Host }
git add -A
git status --short | Out-Host
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) { git commit -m $Message | Out-Host }
git log --oneline -n 3 | Out-Host

# ---------- 4. Push to the NEW (empty) GitHub repository ----------
$Url = "https://github.com/$Owner/$Name"
git ls-remote "$Url.git" 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { Fail "$Url is not reachable - create the empty repository on GitHub first." }
$remoteHeads = git ls-remote --heads "$Url.git"
$hasOrigin = [bool](git remote | Select-String -SimpleMatch 'origin')
if (-not $hasOrigin) {
    if ($remoteHeads) { Fail "$Url already has commits - not overwriting it." }
    git remote add origin "$Url.git"
}
git push -u origin main | Out-Host
if ($LASTEXITCODE -ne 0) { Fail 'git push failed' }

# ---------- 5. Verify ----------
$local = git rev-parse HEAD
$remote = ((git ls-remote origin refs/heads/main) -split '\s+')[0]
Note "`nlocal HEAD=$local  remote main=$remote  match=$($local -eq $remote)"
Note 'Files in the pushed commit:'
git ls-tree -r --name-only origin/main | ForEach-Object { Note "  $_" }

# ---------- 6. Link file for submission ----------
$linkFile = Join-Path (Split-Path -Parent $Repo) 'github_repo_link.txt'
[System.IO.File]::WriteAllText($linkFile, $Url)
Note "`nWrote $linkFile -> $(Get-Content $linkFile)"

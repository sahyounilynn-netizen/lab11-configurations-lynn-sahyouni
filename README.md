# Lab 11 – Configuration and Deployment Tools

**Student:** Lynn Sahyouni  
**Course:** Software Tools Lab – Fall 2026-2027

A small "Hello World" program packaged two ways:

| Package | Platform | Tool | File |
|---|---|---|---|
| MSI | Windows (x64) | WiX Toolset | `packages/helloworld_Lynn_Sahyouni.msi` |
| DEB | Debian / Ubuntu (WSL) | `dpkg-deb` | `packages/helloworld_Lynn_Sahyouni.deb` |

Both programs print exactly:

```
Hello, World from Lynn_Sahyouni!
```

The optional RPM part (Part 4) was not done.

## Repository layout

```
README.md                      this file (also installed as the README in both packages)
docs/help.txt                  help document
docs/user_guide.txt            user guide
windows/src/HelloWorld.cs      Windows application (C#)
windows/installer/Product.wxs  WiX installer definition
linux/src/helloworld.c         Linux application (C)
linux/build_deb.sh             builds, inspects, installs and runs the DEB
linux/debian/control           copy of the DEBIAN/control file used in the package
packages/                      the built .msi and .deb
screenshots/                   proof screenshots (see the list at the end)
scripts/                       PowerShell scripts that run every step on Windows + WSL
source.zip                     source code + build/configuration files
```

## Prerequisites

**Windows**
- Windows 10/11 x64
- C# compiler `csc.exe` (included with .NET Framework 4.x in `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\`)
- WiX Toolset v4 or v5 command line (`wix`). It can be installed with the .NET SDK:
  `dotnet tool install --global wix --version 5.0.2`

**Linux (Ubuntu in WSL, or any Debian-based system)**
- `gcc`, `dpkg-dev` (for `dpkg-deb`), `file`:
  `sudo apt update && sudo apt install build-essential dpkg-dev file`

## Building

### Windows executable and MSI

Run these from the repository root in PowerShell (they work from a fresh clone):

```powershell
# 1. create the build folder (it is not stored in Git)
New-Item -ItemType Directory -Force -Path windows\build | Out-Null

# 2. compile the program
C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:exe /platform:x64 `
    /out:windows\build\HelloWorld_Lynn_Sahyouni.exe windows\src\HelloWorld.cs

# 3. build the MSI (needs the wix command from the prerequisites)
wix build windows\installer\Product.wxs -arch x64 `
    -d BinDir=windows\build -d DocDir=docs -d RootDir=. `
    -o packages\helloworld_Lynn_Sahyouni.msi
```

Or run every step (compile, build, show properties, remove any earlier install of this package,
install, run, screenshots):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\1_windows_msi.ps1
```

### Linux executable and DEB

```bash
gcc -Wall -O2 -o helloworld linux/src/helloworld.c        # what the script does first
bash linux/build_deb.sh build "<maintainer-email>"         # builds packages/helloworld_Lynn_Sahyouni.deb
```

From Windows, `scripts\2_linux_deb.ps1` runs the same script inside WSL (build → inspect → install → run)
and takes the maintainer e-mail from the Git configuration.

## Installation

**Windows**
```powershell
msiexec /i packages\helloworld_Lynn_Sahyouni.msi /qb
```
(or double-click the `.msi`) and approve the UAC prompt.

**Linux**
```bash
sudo dpkg -i packages/helloworld_Lynn_Sahyouni.deb
```

## Running

| Platform | Command |
|---|---|
| Windows | `& "C:\Program Files\Lynn Sahyouni\HelloWorld\HelloWorld_Lynn_Sahyouni.exe"` or Start Menu → *HelloWorld Lynn Sahyouni* |
| Linux | `helloworld` |

## Verification

**Windows**
- Settings → Apps → Installed apps (or Control Panel → Programs and Features) lists
  **HelloWorld Lynn Sahyouni**, publisher **Lynn Sahyouni**, version **1.0.0**.
- Files are in `C:\Program Files\Lynn Sahyouni\HelloWorld\` and `...\HelloWorld\docs\`.

**Linux**
```bash
dpkg-deb --info packages/helloworld_Lynn_Sahyouni.deb      # metadata from the control file
dpkg-deb --contents packages/helloworld_Lynn_Sahyouni.deb  # files inside the package
dpkg -l | grep helloworld                                  # installed? (status "ii")
dpkg -s helloworld-lynn-sahyouni                           # full installed status
dpkg -L helloworld-lynn-sahyouni                           # installed file list
```

## Removal

| Platform | Command |
|---|---|
| Windows | Settings → Apps → Installed apps → HelloWorld Lynn Sahyouni → Uninstall, or `msiexec /x packages\helloworld_Lynn_Sahyouni.msi` |
| Linux | `sudo dpkg -r helloworld-lynn-sahyouni` (or `bash linux/build_deb.sh remove`) |

## How the MSI is organised (features, components, directories)

An MSI file is a small database that Windows Installer reads. `Product.wxs` describes it:

- **Package** – product name *HelloWorld Lynn Sahyouni*, manufacturer *Lynn Sahyouni*, version 1.0.0,
  per-machine install, and an `UpgradeCode` that stays the same for future versions
  (`MajorUpgrade` lets a newer version replace an older one).
- **Directories** – where files go on the target machine:
  - `C:\Program Files\Lynn Sahyouni\HelloWorld\` – the executable
  - `C:\Program Files\Lynn Sahyouni\HelloWorld\docs\` – README.md, help.txt, user_guide.txt
  - `Start Menu\Programs\HelloWorld Lynn Sahyouni\` – shortcuts
- **Components** – the smallest unit Windows Installer installs, repairs and removes. There is one
  component per file (the exe and each document) plus one for the Start Menu shortcuts. Each component has
  a key path so Windows can tell whether it is installed.
- **Features** – groups of components a user could choose:
  *HelloWorld application* (required), *Documentation* and *Start Menu shortcuts*.

Because the program is a console app, its Start Menu shortcut runs it through `cmd /k` so the window stays
open long enough to read the message.

## How the DEB is organised (structure and control file)

A `.deb` is an archive with two parts: the files to install and the control information. It is built from a
folder that mirrors the target filesystem:

```
helloworld_Lynn_Sahyouni/
├── DEBIAN/control                                   package metadata
└── usr/
    ├── local/bin/helloworld                         the program
    └── share/doc/helloworld-lynn-sahyouni/          README.md, help.txt, user_guide.txt
```

`DEBIAN/control` (copy in `linux/debian/control`) tells `dpkg`/`apt` what the package is:

| Field | Meaning |
|---|---|
| `Package` | package name used by dpkg (`helloworld-lynn-sahyouni`; names must be lowercase) |
| `Version` | 1.0 |
| `Section` / `Priority` | category (`utils`) and importance (`optional`) |
| `Architecture` | CPU the binary was compiled for – read from `dpkg --print-architecture` and checked against the binary with `file` |
| `Depends` | `libc6`, the C library the program links to |
| `Installed-Size` | size in KiB after install |
| `Maintainer` | Lynn Sahyouni and e-mail (from the Git configuration) |
| `Description` | one-line summary, then an indented longer description |

### Corrections to the handout commands

- The handout's `cat <<EOF` example is flattened onto a few lines; each field must be on its own line, and
  the long description lines must start with a space.
- Building inside `/mnt/c/...` in WSL fails because NTFS reports every file as permission 777 and
  `dpkg-deb` rejects a `DEBIAN` folder with 777. The script assembles the package in the WSL home folder
  (`~/lab11_deb_build`) and copies the finished `.deb` back.
- `dpkg-deb --root-owner-group --build` (the same operation as `dpkg -b`) is used so installed files are
  owned by root instead of the WSL user.
- The maintainer is a real name and e-mail instead of the handout placeholder, and the package and file
  names use the student name instead of `myapp`.

## Screenshots

| File | Shows |
|---|---|
| `01_msi_build_wix.png` | WiX build command creating the MSI |
| `02_msi_package_properties.png` | MSI properties, features, directories and components read from the package |
| `03_msi_installation.png` | `msiexec` install result, uninstall registry entry, installed files |
| `04_msi_installed_apps_entry.png` | Settings → Installed apps searched for *HelloWorld Lynn Sahyouni* (name, version, publisher) |
| `05_msi_run_installed_app.png` | running the installed Windows executable |
| `06_deb_build_command.png` | gcc compile and the `dpkg-deb --build` command |
| `07_deb_metadata_verification.png` | `dpkg-deb --info` / `--contents` |
| `08_deb_install_dpkg_verification.png` | `sudo dpkg -i`, `dpkg -l \| grep helloworld`, `dpkg -s` |
| `09_deb_run_installed_app.png` | running the installed Linux program and `dpkg -L` (installed files) |

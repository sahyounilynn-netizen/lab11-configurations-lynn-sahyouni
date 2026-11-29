#!/usr/bin/env bash
# build_deb.sh - Lab 11 Part 3: build, inspect, install and run the DEB package.
# Author: Lynn Sahyouni
#
# Usage (inside Ubuntu/Debian or WSL, from the repository root):
#   bash linux/build_deb.sh deps                        # install gcc/dpkg-dev/file if missing
#   bash linux/build_deb.sh build   "<maintainer-email>" # compile + build the .deb
#   bash linux/build_deb.sh inspect                     # show metadata and contents
#   bash linux/build_deb.sh install                     # sudo dpkg -i + dpkg verification
#   bash linux/build_deb.sh run                         # run the installed program
#   bash linux/build_deb.sh remove                      # uninstall
#
# Fixes compared with the handout:
#   * The package is assembled in the Linux home directory, not on /mnt/c: NTFS shows every
#     file as 0777, and dpkg-deb refuses a DEBIAN directory with permissions 777.
#   * --root-owner-group makes the installed files owned by root instead of your WSL user.
#   * Architecture is taken from dpkg and checked against the compiled binary.
#   * The control file is written with a correct multi-line heredoc and an extended description.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_NAME="helloworld-lynn-sahyouni"          # Debian package name (lowercase, no underscores)
PKG_FILE="helloworld_Lynn_Sahyouni"          # required file name -> helloworld_Lynn_Sahyouni.deb
VERSION="1.0"
BUILD="$HOME/lab11_deb_build"
PKGROOT="$BUILD/$PKG_FILE"
DEB="$BUILD/$PKG_FILE.deb"

show() { printf '\033[1;33m$ %s\033[0m\n' "$*"; }
run()  { show "$*"; "$@"; }

deps() {
    local missing=()
    command -v gcc >/dev/null      || missing+=(build-essential)
    command -v dpkg-deb >/dev/null || missing+=(dpkg-dev)
    command -v file >/dev/null     || missing+=(file)
    if (( ${#missing[@]} )); then
        echo "Installing missing tools: ${missing[*]}"
        run sudo apt-get update
        run sudo apt-get install -y "${missing[@]}"
    fi
    grep PRETTY_NAME /etc/os-release
    gcc --version | head -1; dpkg-deb --version | head -1; file --version | head -1
}

build() {
    local email="${1:-}"
    if [[ -z "$email" ]]; then email="$(git config --global user.email || true)"; fi
    if [[ -z "$email" ]]; then echo "ERROR: no maintainer e-mail given and none in git config" >&2; exit 1; fi

    rm -rf "$BUILD"; mkdir -p "$BUILD"
    cp "$REPO/linux/src/helloworld.c" "$REPO/README.md" "$REPO/docs/user_guide.txt" "$REPO/docs/help.txt" "$BUILD/"
    cd "$BUILD"
    echo "(working in $BUILD - Linux filesystem, not /mnt/c)"
    echo "== 1. Compile =="
    run gcc -Wall -O2 -o helloworld helloworld.c
    run file helloworld

    local arch
    arch="$(dpkg --print-architecture)"
    case "$arch:$(file -b helloworld)" in
        amd64:*x86-64*|arm64:*aarch64*|i386:*80386*|armhf:*ARM*) ;;
        *) echo "ERROR: binary does not match dpkg architecture $arch" >&2; exit 1 ;;
    esac

    local P="$PKG_FILE"
    echo "== 2. Directory structure =="
    run mkdir -p "$P/DEBIAN" "$P/usr/local/bin" "$P/usr/share/doc/$PKG_NAME"
    run install -m 0755 helloworld "$P/usr/local/bin/"
    run install -m 0644 README.md user_guide.txt help.txt "$P/usr/share/doc/$PKG_NAME/"

    echo "== 3. DEBIAN/control =="
    local size
    size="$(du -sk --exclude=DEBIAN "$P" | cut -f1)"
    cat > "$P/DEBIAN/control" <<EOF
Package: $PKG_NAME
Version: $VERSION
Section: utils
Priority: optional
Architecture: $arch
Depends: libc6
Installed-Size: $size
Maintainer: Lynn Sahyouni <$email>
Description: Simple Hello World application (Lab 11)
 Prints "Hello, World from Lynn_Sahyouni!" to the console.
 Built for the Software Tools Lab, Lab 11 - Configuration and Deployment Tools.
EOF
    chmod 0755 "$P/DEBIAN"; chmod 0644 "$P/DEBIAN/control"
    run cat "$P/DEBIAN/control"

    echo "== 4. Build the package =="
    run dpkg-deb --root-owner-group --build "$P"
    run ls -l "$P.deb"

    mkdir -p "$REPO/packages" "$REPO/linux/debian"
    cp "$DEB" "$REPO/packages/"
    cp "$PKGROOT/DEBIAN/control" "$REPO/linux/debian/control"
    echo "Copied to packages/$PKG_FILE.deb and linux/debian/control"
}

inspect() {
    cd "$REPO"
    run dpkg-deb --info "packages/$PKG_FILE.deb"
    run dpkg-deb --contents "packages/$PKG_FILE.deb"
    run dpkg-deb --field "packages/$PKG_FILE.deb" Package Version Architecture Maintainer
}

install_pkg() {
    cd "$REPO"
    run sudo dpkg -i "packages/$PKG_FILE.deb"
    show "dpkg -l | grep helloworld"; dpkg -l | grep helloworld
    run dpkg -s "$PKG_NAME"
}

run_app() {
    run which helloworld
    run helloworld
    echo "exit code: $?"
    run dpkg -L "$PKG_NAME"
}

remove_pkg() {
    run sudo dpkg -r "$PKG_NAME"
    dpkg -l | grep helloworld || echo "$PKG_NAME is no longer installed"
}

case "${1:-}" in
    deps)    deps ;;
    build)   build "${2:-}" ;;
    inspect) inspect ;;
    install) install_pkg ;;
    run)     run_app ;;
    remove)  remove_pkg ;;
    all)     build "${2:-}"; inspect; install_pkg; run_app ;;
    *) echo "usage: $0 {build [email]|inspect|install|run|remove|all [email]}" >&2; exit 2 ;;
esac

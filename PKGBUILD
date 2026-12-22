# Maintainer: MicLeh <micleh at proton dot me>

# Built by GitHub Actions (.github/workflows/build.yml), always from a release
# tag of the author, pinned to its commit. bump.sh rewrites the pinned lines.
pkgname=karere
pkgver=4.7.1
pkgrel=1
pkgdesc="A fast, native WhatsApp client for Linux with GTK4/LibAdwaita (v4 CEF build)"
url="https://github.com/tobagin/karere"
arch=('x86_64')
license=('GPL-3.0-or-later')
depends=(
  'gtk4'
  'libadwaita'
  'glib2'
  'dbus'
  'nss'
  'nspr'
  'alsa-lib'
  'libpulse'
  'fontconfig'
  'expat'
  'libxkbcommon'
  'libx11'
  'libxcb'
  'libxcomposite'
  'libxdamage'
  'libxext'
  'libxfixes'
  'libxrandr'
  'libxcursor'
  'libxi'
  'libxss'
  'libxinerama'
  'mesa'
  'libglvnd'
  'systemd-libs'
  'at-spi2-core'
)
makedepends=(
  'git'
  'rust'
  'meson'
  'ninja'
  'cmake'
  'gcc'
  'patchelf'
  'blueprint-compiler'
  'desktop-file-utils'
  'gettext'
)
conflicts=('karere-git' 'karere-bin')
options=('!lto' '!debug')

# Commit of the tag v$pkgver, and the CEF build (Chromium with proprietary
# codecs) that this version's Flatpak manifest names, with its checksum.
_commit=0055534d0e8ce766bf25071cfe679b8d13e70b7c
_cef_tag=cef-156.0.31-proprietary-codecs
_cef_ver=156.0.31+ge603d97+chromium-156.0.8078.100
_cef_sha256=7b4634eed06ff6a808eea3d2590b5ef0b914364077b44dbcfc6558a5de76fbbc
_cef_archive="cef_binary_${_cef_ver}_linux64_minimal.zip"

source=(
  "karere::git+https://github.com/tobagin/karere.git#commit=$_commit"
  "$_cef_archive::https://github.com/tobagin/karere/releases/download/${_cef_tag}/${_cef_archive//+/%2B}"
)
sha256sums=('SKIP'
            "$_cef_sha256")
noextract=("$_cef_archive")

_cef_dir() {
  if compgen -G "$srcdir/cef-src/cef_binary_*" >/dev/null; then
    find "$srcdir/cef-src" -mindepth 1 -maxdepth 1 -type d -name 'cef_binary_*' | head -n1
  else
    printf '%s\n' "$srcdir/cef-src"
  fi
}

prepare() {
  cd "$srcdir/karere"
  grep -qx "version = \"$pkgver\"" Cargo.toml
  # The downloaded CEF must be the version the cef crate was built for.
  local _crate
  _crate="$(awk '/^name = "cef"$/ { getline; print; exit }' Cargo.lock | sed -E 's/.*\+([0-9.]+)".*/\1/')"
  if [[ $_crate != "${_cef_ver%%+*}" ]]; then
    echo "Cargo.lock needs CEF $_crate, but this PKGBUILD downloads ${_cef_ver%%+*}:" \
      "update _cef_ver, _cef_tag and the checksums" >&2
    return 1
  fi
}

build() {
  cd "$srcdir/karere"

  # Keep $srcdir out of the binary (panic paths, file!() strings, debug info).
  export RUSTFLAGS="--remap-path-prefix=$srcdir=/build"

  mkdir -p "$srcdir/cef-src"
  bsdtar -xf "$srcdir/$_cef_archive" -C "$srcdir/cef-src"

  # Stage CEF under a fake root so cef-dll-sys finds it and the build.rs
  # rpath points at the *final* install path (/usr/lib/karere/cef).
  local cef_src cef_stage
  cef_src="$(_cef_dir)"
  cef_stage="$srcdir/cef-staging/usr/lib/karere/cef"
  mkdir -p "$cef_stage"
  cp -a "$cef_src/include" "$cef_src/libcef_dll" "$cef_src/cmake" "$cef_src/CMakeLists.txt" "$cef_stage/"
  cp -a "$cef_src/Release/." "$cef_stage/"
  cp -a "$cef_src/Resources/." "$cef_stage/"
  # cef-dll-sys validates the CEF dir against this file and bails with a
  # version mismatch if the archive name does not parse to a cef version.
  printf '{"type":"minimal","name":"cef_binary_%s_%s_minimal.tar.bz2","sha1":"0000000000000000000000000000000000000000"}\n' \
    "$_cef_ver" linux64 > "$cef_stage/archive.json"

  export CEF_PATH="$cef_stage"

  meson setup build \
    --prefix=/usr \
    --bindir=lib/karere/cef \
    --buildtype=release \
    -Dprofile=default
  meson compile -C build
}

package() {
  cd "$srcdir/karere"

  # --no-rebuild: meson install would otherwise re-run the cargo custom target
  # inside fakeroot, where makepkg resets RUSTFLAGS, and cargo would rebuild
  # the binary without the $srcdir remap.
  DESTDIR="$pkgdir" meson install -C build --no-rebuild

  local cef_src
  cef_src="$(_cef_dir)"

  install -d "$pkgdir/usr/lib/karere/cef"
  cp -a "$cef_src/Release/." "$pkgdir/usr/lib/karere/cef/"
  cp -a "$cef_src/Resources/." "$pkgdir/usr/lib/karere/cef/"

  # Replace the build-time staging path baked in by build.rs: libcef.so lies
  # next to the program, also for Chromium's child processes (same binary).
  patchelf --set-rpath '$ORIGIN' "$pkgdir/usr/lib/karere/cef/karere"

  # Karere looks for its translations in ./locale of the current directory.
  install -d "$pkgdir/usr/share/karere" "$pkgdir/usr/bin"
  mv "$pkgdir/usr/share/locale" "$pkgdir/usr/share/karere/locale"
  printf '%s\n' '#!/bin/sh' 'cd /usr/share/karere || exit 1' \
    'exec /usr/lib/karere/cef/karere "$@"' >"$pkgdir/usr/bin/karere"
  chmod 755 "$pkgdir/usr/bin/karere"
  install -Dm644 LICENSE -t "$pkgdir/usr/share/licenses/$pkgname/"
}

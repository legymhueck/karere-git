#!/usr/bin/env bash
# Points the PKGBUILD at the newest release tag (vX.Y.Z) of tobagin/karere:
# version, commit, and the CEF build named in that version's Flatpak manifest.
# Changes nothing if it is up to date. Runs no code of the project.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

upstream=https://github.com/tobagin/karere
die() {
  echo "ERROR: $*" >&2
  exit 1
}

refs=$(git ls-remote --tags "$upstream.git" 'refs/tags/v*')
ver=$(sed -nE 's|.*refs/tags/v([0-9]+\.[0-9]+\.[0-9]+)$|\1|p' <<<"$refs" | sort -V | tail -1)
[[ $ver ]] || die "no release tag found"
# An annotated tag has a second line (^{}) with the commit it points to.
commit=$(awk -v t="refs/tags/v$ver" '$2 == t { c = $1 } $2 == t "^{}" { p = $1 } END { print p ? p : c }' <<<"$refs")
[[ $commit =~ ^[0-9a-f]{40}$ ]] || die "no commit for v$ver"

old=$(sed -n 's/^pkgver=//p' PKGBUILD)
old_commit=$(sed -n 's/^_commit=//p' PKGBUILD)
if [[ $ver == "$old" ]]; then
  # A tag that was moved after its release is a warning sign: a person decides.
  [[ $commit == "$old_commit" ]] || die "tag v$ver moved from $old_commit to $commit"
  echo "up to date: $ver"
  exit 0
fi

manifest=$(curl -fsSL "https://raw.githubusercontent.com/tobagin/karere/$commit/packaging/io.github.tobagin.karere.yml")
line=$(grep -A1 -E 'url: .*/cef_binary_[^/]*_linux64_minimal\.zip$' <<<"$manifest")
[[ $(wc -l <<<"$line") == 2 ]] || die "expected exactly one CEF archive for x86_64"
[[ $line =~ releases/download/(cef-[0-9.]+-proprietary-codecs(-[0-9]+)?)/cef_binary_([0-9A-Za-z.%-]+)_linux64_minimal\.zip ]] ||
  die "unexpected CEF address: $line"
cef_tag=${BASH_REMATCH[1]}
cef_ver=${BASH_REMATCH[3]//%2B/+}
[[ $line =~ sha256:\ ([0-9a-f]{64}) ]] || die "no CEF checksum"
cef_sha=${BASH_REMATCH[1]}

sed -i -E -e "s|^pkgver=.*|pkgver=$ver|" -e 's|^pkgrel=.*|pkgrel=1|' -e "s|^_commit=.*|_commit=$commit|" \
  -e "s|^_cef_tag=.*|_cef_tag=$cef_tag|" -e "s|^_cef_ver=.*|_cef_ver=$cef_ver|" \
  -e "s|^_cef_sha256=.*|_cef_sha256=$cef_sha|" PKGBUILD
echo "$old -> $ver ($commit, CEF ${cef_ver%%+*})"

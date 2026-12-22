#!/usr/bin/env bash
# Installs Blender on a GitHub Actions runner from the releases of this repository.
# Called by action.yml, which sets INPUT_VERSION, REPO and GH_TOKEN.
set -euo pipefail

fail() {
  echo "::error::setup-blender: $*"
  exit 1
}

command -v gh >/dev/null || fail "the GitHub CLI (gh) is needed, and this runner does not have it"

case "$RUNNER_OS-$RUNNER_ARCH" in
  Linux-X64) suffix=linux-x64.tar.xz ;;
  Windows-X64) suffix=windows-x64.zip ;;
  *) fail "only x64 Linux and Windows runners are supported, this one is $RUNNER_OS on $RUNNER_ARCH" ;;
esac

# A Blender release has a tag such as 5.3.1. The tags of the action itself start with v.
releases=$(gh release list -R "$REPO" --limit 1000 --json tagName --jq '.[].tagName')
available=$(grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' <<<"$releases" | sort -V || true)
if [ "$INPUT_VERSION" = latest ]; then
  version=$(tail -n 1 <<<"$available")
elif [[ "$INPUT_VERSION" =~ ^[0-9]+\.[0-9]+$ ]]; then
  version=$(grep -E "^${INPUT_VERSION/./\\.}\." <<<"$available" | tail -n 1 || true)
else
  version=$(grep -Fx -- "$INPUT_VERSION" <<<"$available" || true)
fi
[ -n "$version" ] || fail "no Blender '$INPUT_VERSION' in $REPO, it has: ${available//$'\n'/, }"

temp=$RUNNER_TEMP
if [ "$RUNNER_OS" = Windows ]; then
  temp=$(cygpath -u "$temp")
fi
name="blender-$version-$suffix"
download="$temp/setup-blender/download"
dest="$temp/setup-blender/$version"
rm -rf "$download" "$dest"
mkdir -p "$download" "$dest"

echo "Downloading $name"
gh release download "$version" -R "$REPO" -D "$download" -p "$name" -p "blender-$version.sha256"

expected=$(awk -v name="$name" '$2 == name { print $1 }' "$download/blender-$version.sha256")
actual=$(sha256sum <"$download/$name")
actual=${actual%% *}
[ -n "$expected" ] || fail "no checksum for $name"
[ "$actual" = "$expected" ] || fail "$name has checksum $actual, expected $expected"

echo "Extracting to $dest"
case "$RUNNER_OS" in
  Linux)
    tar -xJf "$download/$name" -C "$dest" --strip-components=1
    bin=$dest
    exe=$bin/blender
    ;;
  Windows)
    # The tar of Windows reads zip files and is much faster than unzip
    "$(cygpath -u "$SYSTEMROOT")/System32/tar.exe" -xf "$(cygpath -w "$download/$name")" \
      -C "$(cygpath -w "$dest")" --strip-components=1
    bin=$(cygpath -w "$dest")
    exe="$bin\\blender.exe"
    ;;
esac
rm -rf "$download"
[ -x "$exe" ] || fail "$name did not contain Blender where it was expected"

echo "$bin" >>"$GITHUB_PATH"
{
  echo "version=$version"
  echo "path=$exe"
} >>"$GITHUB_OUTPUT"
echo "Installed Blender $version: $exe"
